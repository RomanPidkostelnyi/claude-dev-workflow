#!/usr/bin/env bash
set -uo pipefail

source "${WF_ROOT:-$HOME/.claude-dev-workflow}/config.env"

SPECS=$SPECS_DIR
APP_REPO=$(git rev-parse --show-toplevel)
BASE="origin/$BASE_BRANCH"

echo "specs commit: $(git -C "$SPECS" rev-parse --short "$BASE")"
echo "app commit: $(git -C "$APP_REPO" rev-parse --short "$BASE")"

read_spec_row() {
  git -C "$SPECS" grep -h -A3 -E "^ *- $1:" "$BASE" -- '*.yaml' |
    awk 'NR > 1 && /^ *- C[0-9]+:/ { exit } { print }'
}

classify_row() {
  if [ -z "$1" ]; then
    echo "not-on-$BASE_BRANCH"
  elif echo "$1" | grep -q 'e2e: candidate'; then
    echo "candidate"
  else
    echo "no-candidate"
  fi
}

for id in "$@"; do
  row=$(read_spec_row "$id")
  status=$(classify_row "$row")
  yaml_file=$(git -C "$SPECS" grep -l -E "^ *- $id:" "$BASE" -- '*.yaml' | head -1 | cut -d: -f2-)
  test_file=$(git -C "$APP_REPO" grep -l -F "[$id]" "$BASE" -- "$E2E_TESTS_DIR" | head -1 | cut -d: -f2-)
  printf '%s\t%s\ttest=%s\t%s\n' "$id" "$status" "${test_file:-none}" "${yaml_file:-none}"
done
