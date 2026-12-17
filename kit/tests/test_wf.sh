#!/usr/bin/env bash
set -uo pipefail
WF="$(cd "$(dirname "$0")/../bin" && pwd)/wf"
export WF_ROOT=$(mktemp -d)
cat >"$WF_ROOT/config.env" <<EOF
TICKET_PREFIX="ABC"
BASE_BRANCH="develop"
ACCOUNTS_FILE="$WF_ROOT/accounts.env"
DEFAULT_ACCOUNT="USER1"
LOGIN_URL="http://127.0.0.1:9/login"
LOGIN_FIELDS="login password"
LOGIN_TOKEN_FIELD="token"
LOGIN_CHECK_URL="http://127.0.0.1:9/profile"
LOGIN_COOKIE="auth_token"
EOF
printf 'USER1_USER=one\nUSER1_PASS=secret\n' >"$WF_ROOT/accounts.env"
passed=0
failed=0
expect() {
  if [ "$2" = "$3" ]; then
    passed=$((passed + 1))
    echo "ok   $1"
  else
    failed=$((failed + 1))
    echo "FAIL $1: expected '$2', got '$3'"
  fi
}
cd "$(mktemp -d)"
git init -q .
git -c user.name=t -c user.email=t@t commit -q --allow-empty -m start
sleep 600 &
one=$!
sleep 600 &
two=$!

for round in 1 2 3 4 5; do
  WF_SESSION_PID=$one $WF take r-one --tickets ABC-$round >/dev/null &
  a=$!
  WF_SESSION_PID=$two $WF take r-two --tickets ABC-$round >/dev/null &
  b=$!
  wait $a; ra=$?
  wait $b; rb=$?
  expect "race $round has one winner" "3" "$((ra + rb))"
done

WF_SESSION_PID=$one $WF take r-one --tickets "ABC-50, ABC-51" --branch feat/x >/dev/null
WF_SESSION_PID=$two $WF take r-two --tickets ABC-99 --branch feat/x >/dev/null
expect "same branch is refused" 3 $?
WF_SESSION_PID=$two $WF take r-two --tickets ABC-51 >/dev/null
expect "ticket of a batch is refused" 3 $?
$WF check ABC-51 >/dev/null
expect "check finds a taken ticket" 3 $?
$WF check ABC-777 >/dev/null
expect "check finds a free ticket" 0 $?
$WF check feat/x >/dev/null
expect "check finds a taken branch" 3 $?
WF_SESSION_PID=$one $WF take r-one-new --tickets ABC-50 >/dev/null
expect "a new run of a live session does not steal" 3 $?

git checkout -q -b feat/y
echo change > file.txt
sleep 600 &
three=$!
WF_SESSION_PID=$three $WF take r-three --tickets ABC-60 --branch feat/y >/dev/null
kill $three; wait $three 2>/dev/null
$WF list | grep -q "ABC-60.*ended.*unsaved changes"
expect "ended session shows unsaved work" 0 $?
WF_SESSION_PID=$two $WF take r-two --tickets ABC-60 >/dev/null
expect "ended session with unsaved work is protected" 3 $?
git add file.txt && git -c user.name=t -c user.email=t@t commit -q -m work
WF_SESSION_PID=$two $WF take r-two --tickets ABC-60 >/dev/null
expect "ended session with unpushed commits is protected" 3 $?
git checkout -q -b feat/z HEAD~1
sleep 600 &
four=$!
WF_SESSION_PID=$four $WF take r-four --tickets ABC-70 >/dev/null
kill $four; wait $four 2>/dev/null
WF_SESSION_PID=$two $WF take r-two --tickets ABC-70 >/dev/null
expect "ended session with nothing to lose is taken over" 0 $?

WF_SESSION_PID=$one $WF release r-one --tickets ABC-51 >/dev/null
WF_SESSION_PID=$two $WF take r-two --tickets ABC-50 >/dev/null
expect "released batch is free" 0 $?

p1=$(WF_SESSION_PID=$one $WF ports r-one)
p2=$(WF_SESSION_PID=$two $WF ports r-two)
expect "two runs get different ports" "different" "$([ "$p1" != "$p2" ] && echo different || echo same)"
busy=$(lsof -nP -iTCP:3170 -sTCP:LISTEN -t | head -1)
[ -n "$busy" ] && expect "busy port 3170 is skipped" "skipped" "$(echo "$p1 $p2" | grep -q 3170 && echo used || echo skipped)"

pids=""
for n in 1 2 3 4; do
  $WF slot heavy -- sleep 30 &
  pids="$pids $!"
done
sleep 2
$WF slot heavy --wait 1 -- true 2>/dev/null
expect "fifth heavy job waits and gives up" 3 $?
first=$(echo $pids | cut -d' ' -f1)
kill -TERM $first; wait $first 2>/dev/null
$WF slot heavy --wait 5 -- true
expect "slot is free after a job is stopped" 0 $?
second=$(echo $pids | cut -d' ' -f2)
kill -9 $second; wait $second 2>/dev/null
$WF slot heavy --wait 5 -- true
expect "slot is free after a crash" 0 $?
$WF slot heavy --wait 5 -- bash -c 'exit 7'
expect "exit code of the job is kept" 7 $?

WF_SESSION_PID=$one $WF login localhost:3170 2>/dev/null
expect "login refuses an origin without a scheme" 1 $?
WF_SESSION_PID=$one $WF login http://localhost:3170 --account nobody 2>/dev/null
expect "login refuses an account that the accounts file does not have" 1 $?
expect "login writes no token for a refused account" "absent" "$([ -e "$WF_ROOT/state/token-nobody" ] && echo present || echo absent)"
kill $one $two $pids 2>/dev/null
pkill -P $$ sleep 2>/dev/null
echo "passed $passed, failed $failed"
[ "$failed" = 0 ]
