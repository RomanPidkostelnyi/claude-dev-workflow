#!/usr/bin/env bash
set -euo pipefail

source "${WF_ROOT:-$HOME/.claude-dev-workflow}/config.env"

if [ "$#" -lt 1 ]; then
  echo "usage: collect.sh <out_dir> [--fix-tests] [PR …]  (PR: 5740, #5740 or <repository name>#<n>)" >&2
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

repo_keys=(app ${OTHER_PR_REPOS:-})

me=$(gh api user --jq .login)

slug_of() {
  case "$1" in
    app) echo "$APP_GITHUB" ;;
    backend) echo "$BACKEND_GITHUB" ;;
    specs) echo "$SPECS_GITHUB" ;;
  esac
}

clone_of() {
  case "$1" in
    app) echo "$APP_REPO_DIR" ;;
    backend) echo "$BACKEND_DIR" ;;
    specs) echo "$SPECS_DIR" ;;
  esac
}

name_of() {
  local slug
  slug=$(slug_of "$1")
  echo "${slug#*/}"
}

key_of_name() {
  local repo_key
  for repo_key in "${repo_keys[@]}"; do
    if [ "$(name_of "$repo_key")" = "$1" ]; then
      echo "$repo_key"
      return
    fi
  done
}

label_of() {
  if [ "$1" = app ]; then
    echo "#$2"
  else
    echo "$(name_of "$1")#$2"
  fi
}

file_of() {
  if [ "$1" = app ]; then
    echo "$out_dir/pr-$2.json"
  else
    echo "$out_dir/$(name_of "$1")-pr-$2.json"
  fi
}

find_test_state() {
  local branch=$1
  local head=$2
  local repo_key=$3
  local result_file="$recordings_dir/${branch#"$BRANCH_PREFIX"/}/result.md"
  local tested_head
  if [ "$use_tests" = false ] || [ "$repo_key" != app ]; then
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

prs=()
for argument in "$@"; do
  repo_key=app
  if [[ "$argument" == ?*"#"* ]]; then
    repo_key=$(key_of_name "${argument%%#*}")
  fi
  if [ -z "$repo_key" ]; then
    echo "collect.sh: the repository of $argument is not the app repository or in OTHER_PR_REPOS" >&2
    exit 1
  fi
  prs+=("$repo_key ${argument##*#}")
done

old_tests=""
if [ "${#prs[@]}" -eq 0 ]; then
  for repo_key in "${repo_keys[@]}"; do
    while IFS=$'\t' read -r number is_draft branch head; do
      test_state=$(find_test_state "$branch" "$head" "$repo_key")
      prs+=("$repo_key $number")
      if [ "$is_draft" = true ] && [[ "$test_state" == old:* ]]; then
        old_tests="$old_tests#$number,"
      fi
    done < <(gh pr list -R "$(slug_of "$repo_key")" --author "@me" --state open --limit 100 \
      --json number,isDraft,headRefName,headRefOid \
      --jq '.[] | [.number, .isDraft, .headRefName, .headRefOid] | @tsv')
  done
fi

if [ "${#prs[@]}" -eq 0 ]; then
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
    repo: $repo,
    clone: $clone,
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

for pr in "${prs[@]}"; do
  read -r repo_key number <<<"$pr"
  slug=$(slug_of "$repo_key")
  gh api graphql -f query="$query" -f owner="${slug%/*}" -f name="${slug#*/}" -F number="$number" \
    | jq --arg me "$me" --arg bot "${QA_BOT_LOGIN:-}" --arg status "${QA_BOT_STATUS_HEADING:-}" \
      --arg repo "$slug" --arg clone "$(clone_of "$repo_key")" "$transform" \
      >"$(file_of "$repo_key" "$number")"
done

for repo_key in "${repo_keys[@]}"; do
  branches=()
  if [ "$repo_key" = app ]; then
    branches+=("$BASE_BRANCH")
  fi
  for pr in "${prs[@]}"; do
    read -r pr_key number <<<"$pr"
    if [ "$pr_key" = "$repo_key" ]; then
      file=$(file_of "$pr_key" "$number")
      branches+=("$(jq -r .branch "$file")" "$(jq -r .base "$file")")
    fi
  done
  if [ "${#branches[@]}" -gt 0 ]; then
    git -C "$(clone_of "$repo_key")" fetch --quiet origin $(printf '%s\n' "${branches[@]}" | sort -u)
  fi
done

find_local_state() {
  local clone=$1
  local branch=$2
  local states=()
  local ahead path
  if git -C "$clone" show-ref --verify --quiet "refs/heads/$branch"; then
    ahead=$(git -C "$clone" rev-list --count "origin/$branch..refs/heads/$branch")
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
    /^branch / { if ($2 == ref) print path }' <<<"$(git -C "$clone" worktree list --porcelain)")
  if [ "${#states[@]}" -eq 0 ]; then
    echo "none"
  else
    (IFS=,; echo "${states[*]}")
  fi
}

repo_slugs=()
for repo_key in "${repo_keys[@]}"; do
  repo_slugs+=("$(slug_of "$repo_key")")
done
printf 'me=%s\trepos=%s\told_tests=%s\n' "$me" "$(IFS=,; echo "${repo_slugs[*]}")" \
  "$(echo "${old_tests:-none}" | sed 's/,$//')"
for pr in "${prs[@]}"; do
  read -r repo_key number <<<"$pr"
  file=$(file_of "$repo_key" "$number")
  branch=$(jq -r .branch "$file")
  head=$(jq -r .head "$file")
  jq -r --arg local "$(find_local_state "$(clone_of "$repo_key")" "$branch")" \
    --arg tests "$(find_test_state "$branch" "$head" "$repo_key")" --arg file "$file" \
    --arg label "$(label_of "$repo_key" "$number")" '
    [
      $label,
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
