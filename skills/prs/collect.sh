#!/usr/bin/env bash
set -euo pipefail

source "${WF_ROOT:-$HOME/.claude-dev-workflow}/config.env"

if [ "$#" -lt 1 ]; then
  echo "usage: collect.sh <out_dir> [--fix-tests] [PR number …]" >&2
  exit 1
fi

out_dir=$1
shift
mkdir -p "$out_dir"

use_tests=false
if [ "${1:-}" = "--fix-tests" ]; then
  use_tests=true
  shift
fi

recordings_dir=$RECORDINGS_DIR

me=$(gh api user --jq .login)
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
owner=${repo%/*}
name=${repo#*/}

find_test_state() {
  local branch=$1
  local head=$2
  local result_file="$recordings_dir/${branch#"$BRANCH_PREFIX"/}/result.md"
  local tested_head
  if [ "$use_tests" = false ]; then
    echo "off"
    return
  fi
  if [ ! -f "$result_file" ] || ! grep -q -E '^- Result: (Pass|Fail|Not proven)' "$result_file"; then
    echo "none"
    return
  fi
  tested_head=$(sed -n -E 's/^- Head: ([0-9a-f]+).*/\1/p' "$result_file")
  if [ "$tested_head" = "$head" ]; then
    echo "current:$result_file"
  else
    echo "old:${tested_head:0:10}"
  fi
}

pr_numbers=("$@")
old_tests=""
if [ "${#pr_numbers[@]}" -eq 0 ]; then
  while IFS=$'\t' read -r number is_draft branch head; do
    test_state=$(find_test_state "$branch" "$head")
    pr_numbers+=("$number")
    if [ "$is_draft" = true ] && [[ "$test_state" == old:* ]]; then
      old_tests="$old_tests#$number,"
    fi
  done < <(gh pr list --author "@me" --state open --limit 100 \
    --json number,isDraft,headRefName,headRefOid \
    --jq '.[] | [.number, .isDraft, .headRefName, .headRefOid] | @tsv')
fi

if [ "${#pr_numbers[@]}" -eq 0 ]; then
  echo "No open PR to use."
  exit 0
fi

query='query($owner: String!, $name: String!, $number: Int!) {
  repository(owner: $owner, name: $name) {
    pullRequest(number: $number) {
      number title url isDraft headRefName headRefOid baseRefName mergeable body
      commits(last: 1) {
        nodes {
          commit {
            statusCheckRollup {
              state
              contexts(first: 50) {
                nodes {
                  __typename
                  ... on StatusContext { context state targetUrl }
                  ... on CheckRun { name conclusion detailsUrl }
                }
              }
            }
          }
        }
      }
      reviewThreads(first: 100) {
        pageInfo { hasNextPage }
        nodes {
          id isResolved isOutdated path line originalLine
          comments(first: 100) { nodes { databaseId url author { login } body createdAt } }
        }
      }
      reviews(last: 100) { nodes { url author { login } state body submittedAt } }
      comments(last: 100) { nodes { url author { login } body createdAt } }
    }
  }
}'

transform='
.data.repository.pullRequest as $pr
| def login: .author.login // "ghost";
  ([$pr.reviewThreads.nodes[].comments.nodes[] | select(login == $me) | .createdAt]
   + [$pr.reviews.nodes[] | select(login == $me) | .submittedAt // empty]
   + [$pr.comments.nodes[] | select(login == $me) | .createdAt]
   | max // "1970-01-01T00:00:00Z") as $last_reply
| ($pr.commits.nodes[0].commit.statusCheckRollup // null) as $rollup
| {
    number: $pr.number,
    title: $pr.title,
    url: $pr.url,
    isDraft: $pr.isDraft,
    branch: $pr.headRefName,
    head: $pr.headRefOid,
    base: $pr.baseRefName,
    mergeable: $pr.mergeable,
    build: ($rollup.state // "NONE"),
    failedChecks: [
      ($rollup.contexts.nodes // [])[]
      | if .__typename == "StatusContext"
        then {name: .context, state, url: .targetUrl}
        else {name, state: .conclusion, url: .detailsUrl}
        end
      | select(.state == "FAILURE" or .state == "ERROR" or .state == "TIMED_OUT")
      | {name, url}
    ],
    hasMoreThreads: $pr.reviewThreads.pageInfo.hasNextPage,
    lastReplyAt: $last_reply,
    body: $pr.body,
    threads: [
      $pr.reviewThreads.nodes[]
      | select(.isResolved | not)
      | select((.comments.nodes | last | login) != $me)
      | {
          threadId: .id,
          replyToId: .comments.nodes[0].databaseId,
          path,
          line: (.line // .originalLine),
          isOutdated,
          comments: [.comments.nodes[] | {author: login, createdAt, url, body}]
        }
    ],
    general: (
      [$pr.reviews.nodes[]
        | select(login != $me and .body != "" and (.submittedAt // "") > $last_reply)
        | select((login == $bot and .state == "APPROVED") | not)
        | {kind: "review", author: login, state, createdAt: .submittedAt, url, body}]
      + [$pr.comments.nodes[]
        | select(login != $me and .createdAt > $last_reply)
        | select(($status != "" and (.body | startswith($status))) | not)
        | {kind: "comment", author: login, createdAt, url, body}]
    )
  }'

branches=("$BASE_BRANCH")
for number in "${pr_numbers[@]}"; do
  gh api graphql -f query="$query" -f owner="$owner" -f name="$name" -F number="$number" \
    | jq --arg me "$me" --arg bot "${QA_BOT_LOGIN:-}" --arg status "${QA_BOT_STATUS_HEADING:-}" "$transform" \
      >"$out_dir/pr-$number.json"

  branches+=("$(jq -r .branch "$out_dir/pr-$number.json")" "$(jq -r .base "$out_dir/pr-$number.json")")
done

git fetch --quiet origin $(printf '%s\n' "${branches[@]}" | sort -u)

worktrees=$(git worktree list --porcelain)

find_local_state() {
  local branch=$1
  local states=()
  local ahead path
  if git show-ref --verify --quiet "refs/heads/$branch"; then
    ahead=$(git rev-list --count "origin/$branch..refs/heads/$branch")
    if [ "$ahead" -gt 0 ]; then
      states+=("ahead:$ahead")
    fi
  fi
  while IFS= read -r path; do
    if [ -n "$path" ] && [ -n "$(git -C "$path" status --porcelain)" ]; then
      states+=("dirty:$path")
    fi
  done < <(awk -v ref="refs/heads/$branch" '
    /^worktree / { path = substr($0, 10) }
    /^branch / { if ($2 == ref) print path }' <<<"$worktrees")
  if [ "${#states[@]}" -eq 0 ]; then
    echo "none"
  else
    (IFS=,; echo "${states[*]}")
  fi
}

printf 'me=%s\trepo=%s\told_tests=%s\n' "$me" "$repo" "$(echo "${old_tests:-none}" | sed 's/,$//')"
for number in "${pr_numbers[@]}"; do
  file="$out_dir/pr-$number.json"
  branch=$(jq -r .branch "$file")
  head=$(jq -r .head "$file")
  jq -r --arg local "$(find_local_state "$branch")" \
    --arg tests "$(find_test_state "$branch" "$head")" --arg file "$file" '
    [
      "#\(.number)",
      .branch,
      "draft=\(.isDraft)",
      "threads=\(.threads | length)",
      "general=\(.general | length)",
      "authors=\([.threads[].comments[].author, .general[].author] | unique | join(",") | if . == "" then "none" else . end)",
      "mergeable=\(.mergeable)",
      "build=\(.build)",
      "failed=\([.failedChecks[].name] | join(",") | if . == "" then "none" else . end)",
      "more_threads=\(.hasMoreThreads)",
      "local=\($local)",
      "tests=\($tests)",
      "file=\($file)"
    ] | join("\t")' "$file"
done
