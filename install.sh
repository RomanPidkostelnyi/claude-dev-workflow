#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
WF_HOME="${WF_ROOT:-$HOME/.claude-dev-workflow}"
SKILLS_HOME="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
SKILLS=(work feature prs gaps triage e2e)
TOOLS=(wf match-prs watch-prs cases)
REQUIRED=(
  GITHUB_LOGIN BRANCH_PREFIX APP_GITHUB APP_REPO_DIR BASE_BRANCH SOURCE_DIRS
  TICKET_PREFIX TRACKER_URL TRACKER_LOGIN FEATURE_FIELD
  STAGE_FIELD STAGE_TODO STAGE_IN_PROGRESS STAGE_TESTING STAGE_BLOCKED
  QA_BOT_NAME QA_FAIL_TEXT E2E_TAG E2E_TESTS_DIR
  DEFAULT_SERVER USER_PORTS RECORDINGS_DIR MEMORY_DIR
)
OPTIONAL=(
  SPECS_DIR SPECS_GITHUB SPECS_CASES_DIR BACKEND_DIR BACKEND_GITHUB
  QA_BOT_LOGIN QA_BOT_STATUS_HEADING IGNORED_CHECKS
)
PATH_VALUES=(APP_REPO_DIR SPECS_DIR BACKEND_DIR RECORDINGS_DIR MEMORY_DIR)

is_force=false
if [ "${1:-}" = "--force" ]; then
  is_force=true
fi

fail() {
  echo "install: $*" >&2
  exit 1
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
}

check_targets() {
  [ "$is_force" = true ] && return
  local skill
  for skill in "${SKILLS[@]}"; do
    [ ! -e "$SKILLS_HOME/$skill" ] || fail "$SKILLS_HOME/$skill exists. Run ./install.sh --force to move it to a backup and replace it"
  done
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

move_to_backup() {
  local skill=$1 backup=$2
  mkdir -p "$backup"
  mv "$SKILLS_HOME/$skill" "$backup/"
  echo "moved the old $skill skill to $backup/$skill"
}

install_skill() {
  local skill=$1 file target
  mkdir -p "$SKILLS_HOME/$skill"
  for file in "$REPO_DIR/skills/$skill"/*; do
    target="$SKILLS_HOME/$skill/$(basename "$file")"
    if [[ "$file" == *.md ]]; then
      render "$file" "$target"
    else
      cp "$file" "$target"
      chmod +x "$target"
    fi
  done
}

install_skills() {
  local backup skill
  backup="$WF_HOME/backup/$(date +%Y%m%d-%H%M%S)"
  for skill in "${SKILLS[@]}"; do
    if [ -e "$SKILLS_HOME/$skill" ]; then
      move_to_backup "$skill" "$backup"
    fi
    install_skill "$skill"
  done
}

load_config
check_targets
install_kit
install_skills
echo "installed the kit in $WF_HOME"
echo "installed the skills ${SKILLS[*]} in $SKILLS_HOME"
