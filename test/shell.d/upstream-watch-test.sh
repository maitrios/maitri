#!/bin/bash

set -euo pipefail
source "$(dirname "$0")/base-test.sh"

require_command jq

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
mkdir "$test_tmp/bin"

# gh stub that behaves like GitHub for what the script uses. $TITLES holds "state<TAB>title" lines.
# `issue list` drops closed issues unless --state open is given and returns nothing for a --search,
# as GitHub's tokenizer does for "Sync the v". $GH_FAIL makes `issue list` exit 1.
cat >"$test_tmp/bin/gh" <<'STUB'
#!/bin/bash
echo "$*" >>"$GH_LOG"
if [[ $1 == "issue" && $2 == "list" ]]; then
  [[ -z ${GH_FAIL:-} ]] || { echo "gh: api error" >&2; exit 1; }
  [[ " $* " != *" --search "* ]] || exit 0
  state=all
  [[ " $* " != *" --state open "* ]] || state=open
  while IFS=$'\t' read -r s title; do
    [[ $state == "all" || $s == "open" ]] && printf '%s\n' "$title"
  done <"$TITLES"
elif [[ $1 == "issue" && $2 == "create" ]]; then
  echo "created"
fi
exit 0
STUB
chmod +x "$test_tmp/bin/gh"

# Pull open_issue out of the script, which otherwise fetches from the network on startup.
{
  printf '%s\n' 'set -euo pipefail' 'repo=maitrios/maitri' 'dry=${DRY:-}'
  sed -n '/^open_issue() {/,/^}/p' "$ROOT/tools/upstream-watch"
  printf '%s\n' 'open_issue "Sync the v4.5.0 upstream release" "Sync the v" "body"'
} >"$test_tmp/runner.sh"

# Runs in its own bash so set -e applies the way it does in the script.
run() {
  rc=0
  : >"$test_tmp/gh.log"
  out=$(env PATH="$test_tmp/bin:$PATH" GH_LOG="$test_tmp/gh.log" TITLES="$test_tmp/titles" "$@" bash "$test_tmp/runner.sh" 2>/dev/null) || rc=$?
}
created() { grep -q '^issue create' "$test_tmp/gh.log"; }

printf 'open\tRelease maitri 0.7.5\nopen\tSync the v4.4.0 upstream release\n' >"$test_tmp/titles"
run
[[ $out == "already open: Sync the v4.4.0 upstream release" ]] || fail "an open sync issue should dedupe and be named" "$out"
created && fail "created a duplicate sync issue"
pass "an open sync issue is not duplicated, and the log names it"

printf 'closed\tSync the v4.4.0 upstream release\nopen\tReview upstream quattro commits aa..bb for backports\n' >"$test_tmp/titles"
run
(( rc == 0 )) || fail "run with no open sync issue should succeed" "$out"
created || fail "no open sync issue should create one"
grep '^issue create' "$test_tmp/gh.log" | grep -q -- '--label flare --label upstream-sync' || fail "created issue should carry the flare and upstream-sync labels"
pass "a missing sync issue is created with its labels"

run GH_FAIL=1
(( rc != 0 )) || fail "a failing gh list should abort"
created && fail "created an issue after the list failed"
pass "a failing issue list creates nothing"

run DRY=1
[[ $out == *"would open: Sync the v4.5.0 upstream release"* ]] || fail "dry run should print what it would open" "$out"
created && fail "dry run created an issue"
pass "dry run opens nothing"
