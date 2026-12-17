#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
WF_HOME="${WF_ROOT:-$HOME/.claude-dev-workflow}"
SKILLS=(work feature prs gaps triage e2e)
TOOLS=(wf match-prs watch-prs cases)
MARKER=".installed-by-dev-workflow"
REQUIRED=(
  AGENT_TOOLS
  GITHUB_LOGIN BRANCH_PREFIX APP_GITHUB APP_REPO_DIR BASE_BRANCH SOURCE_DIRS
  TICKET_PREFIX TRACKER_URL TRACKER_LOGIN FEATURE_FIELD
  STAGE_FIELD STAGE_TODO STAGE_IN_PROGRESS STAGE_TESTING STAGE_BLOCKED STAGE_RELEASED
  QA_BOT_NAME QA_FAIL_TEXT E2E_TAG E2E_TESTS_DIR
  DEFAULT_SERVER USER_PORTS RECORDINGS_DIR
)
OPTIONAL=(
  SPECS_DIR SPECS_GITHUB SPECS_CASES_DIR BACKEND_DIR BACKEND_GITHUB
  QA_BOT_LOGIN QA_BOT_STATUS_HEADING IGNORED_CHECKS MEMORY_DIR OTHER_PR_REPOS
  ACCOUNTS_FILE DEFAULT_ACCOUNT LOGIN_URL LOGIN_FIELDS LOGIN_TOKEN_FIELD LOGIN_CHECK_URL LOGIN_COOKIE
)
PATH_VALUES=(APP_REPO_DIR SPECS_DIR BACKEND_DIR RECORDINGS_DIR MEMORY_DIR ACCOUNTS_FILE)

is_force=false
if [ "${1:-}" = "--force" ]; then
  is_force=true
fi

fail() {
  echo "install: $*" >&2
  exit 1
}

skills_dir_of() {
  case "$1" in
    claude) echo "$HOME/.claude/skills" ;;
    codex) echo "$HOME/.agents/skills" ;;
    antigravity) echo "$HOME/.gemini/config/skills" ;;
  esac
}

check_agent_tools() {
  local tool
  for tool in $AGENT_TOOLS; do
    [ -n "$(skills_dir_of "$tool")" ] || fail "unknown tool '$tool' in AGENT_TOOLS. Use claude, codex or antigravity"
  done
}

check_other_pr_repos() {
  local repo_key
  for repo_key in $OTHER_PR_REPOS; do
    case "$repo_key" in
      backend) [ -n "$BACKEND_GITHUB" ] && [ -n "$BACKEND_DIR" ] || fail "OTHER_PR_REPOS has backend, but BACKEND_GITHUB or BACKEND_DIR is empty" ;;
      specs) [ -n "$SPECS_GITHUB" ] && [ -n "$SPECS_DIR" ] || fail "OTHER_PR_REPOS has specs, but SPECS_GITHUB or SPECS_DIR is empty" ;;
      *) fail "unknown repository '$repo_key' in OTHER_PR_REPOS. Use backend or specs" ;;
    esac
  done
}

check_login() {
  [ -n "$LOGIN_URL" ] || return 0
  local name fields
  for name in ACCOUNTS_FILE LOGIN_FIELDS LOGIN_TOKEN_FIELD LOGIN_CHECK_URL LOGIN_COOKIE; do
    [ -n "${!name}" ] || fail "LOGIN_URL is set, but $name is empty"
  done
  fields=($LOGIN_FIELDS)
  [ "${#fields[@]}" -eq 2 ] || fail "LOGIN_FIELDS needs two names: the user field and the password field"
}

load_config() {
  [ -f "$REPO_DIR/config.env" ] || fail "copy config.example.env to config.env and fill it in"
  [ -f "$REPO_DIR/project.md" ] || fail "copy project.example.md to project.md and fill it in"
  set -a
  source "$REPO_DIR/config.env"
  set +a
  export WORKFLOW_REPO_DIR="$REPO_DIR"
  local name value
  for name in "${REQUIRED[@]}"; do
    [ -n "${!name:-}" ] || fail "$name is empty in config.env"
  done
  for name in "${OPTIONAL[@]}"; do
    export "$name=${!name:-}"
  done
  for name in "${PATH_VALUES[@]}"; do
    value=${!name}
    export "$name=${value/#\~/$HOME}"
  done
  check_agent_tools
  check_other_pr_repos
  check_login
}

list_targets() {
  echo "kit $WF_HOME/skills"
  local tool
  for tool in $AGENT_TOOLS; do
    echo "$tool $(skills_dir_of "$tool")"
  done
}

is_foreign_skill() {
  [ -e "$1" ] && [ ! -e "$1/$MARKER" ]
}

check_targets() {
  [ "$is_force" = true ] && return
  local label dir skill
  while read -r label dir; do
    for skill in "${SKILLS[@]}"; do
      if is_foreign_skill "$dir/$skill"; then
        fail "$dir/$skill exists and was not installed by this script. Run ./install.sh --force to move it to a backup and replace it"
      fi
    done
  done < <(list_targets)
}

render() {
  perl -pe 's/\{\{(\w+)\}\}/exists $ENV{$1} ? $ENV{$1} : die "unknown placeholder $1 in $ARGV\n"/ge' "$1" >"$2"
}

write_config() {
  local name
  for name in "${REQUIRED[@]}" "${OPTIONAL[@]}"; do
    printf '%s="%s"\n' "$name" "${!name}"
  done >"$WF_HOME/config.env"
}

install_kit() {
  mkdir -p "$WF_HOME"/{bin,docs,tests,runs,state}
  cp "$REPO_DIR"/kit/bin/* "$WF_HOME/bin/"
  cp "$REPO_DIR"/kit/tests/* "$WF_HOME/tests/"
  local tool doc
  for tool in "${TOOLS[@]}"; do
    chmod +x "$WF_HOME/bin/$tool"
  done
  for doc in "$REPO_DIR"/kit/docs/*.md; do
    render "$doc" "$WF_HOME/docs/$(basename "$doc")"
  done
  cp "$REPO_DIR/project.md" "$WF_HOME/docs/project.md"
  write_config
}

clear_target() {
  local target=$1 backup=$2
  [ -e "$target" ] || return 0
  if [ -e "$target/$MARKER" ]; then
    rm -rf "$target"
    return
  fi
  mkdir -p "$backup"
  mv "$target" "$backup/"
  echo "moved $target to $backup/"
}

install_skill() {
  local source=$1 target=$2 file
  mkdir -p "$target"
  for file in "$source"/*; do
    if [[ "$file" == *.md ]]; then
      render "$file" "$target/$(basename "$file")"
    else
      cp "$file" "$target/"
      chmod +x "$target/$(basename "$file")"
    fi
  done
  touch "$target/$MARKER"
}

install_skills() {
  local backup label dir skill
  backup="$WF_HOME/backup/$(date +%Y%m%d-%H%M%S)"
  while read -r label dir; do
    for skill in "${SKILLS[@]}"; do
      clear_target "$dir/$skill" "$backup/$label"
      install_skill "$REPO_DIR/skills/$skill" "$dir/$skill"
    done
    echo "installed ${SKILLS[*]} for $label in $dir"
  done < <(list_targets)
}

load_config
check_targets
install_kit
install_skills
echo "installed the kit in $WF_HOME"
echo "start a skill with /work in Claude Code and Antigravity, or with \$work in Codex"
