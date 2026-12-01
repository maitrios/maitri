#!/bin/bash

set -euo pipefail
source "$(dirname "$0")/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT
mkdir "$test_tmp/bin"

# gh stub: `issue list` prints the open flare titles from $TITLES and records its arguments;
# `issue create` records the call. A --search query is ignored, as GitHub's tokenizer would defeat it.
cat >"$test_tmp/bin/gh" <<'STUB'
#!/bin/bash
echo "$*" >>"$GH_LOG"
if [[ $1 == "issue" && $2 == "list" ]]; then
  jq -Rn '[inputs | {title: .}]' <"$TITLES" | jq -r '.[].title'
elif [[ $1 == "issue" && $2 == "create" ]]; then
  echo "created"
fi
STUB
chmod +x "$test_tmp/bin/gh"

# Pull open_issue out of the script, which otherwise fetches from the network on startup.
sed -n '/^open_issue() {/,/^}/p' "$ROOT/tools/upstream-watch" >"$test_tmp/open_issue.sh"

run_open_issue() {
  (
    export PATH="$test_tmp/bin:$PATH" GH_LOG="$test_tmp/gh.log" TITLES="$test_tmp/titles"
    repo=maitrios/maitri
    dry=${1:-}
    source "$test_tmp/open_issue.sh"
    open_issue "Sync the v4.5.0 upstream release" "Sync the v" "body"
  )
}

printf 'Release maitri 0.7.5\nSync the v4.5.0 upstream release\n' >"$test_tmp/titles"
: >"$test_tmp/gh.log"
out=$(run_open_issue)
[[ $out == "already open: Sync the v" ]] || fail "existing sync issue should dedupe" "$out"
! grep -q '^issue create' "$test_tmp/gh.log" || fail "created a duplicate sync issue"
grep -q -- '--label flare' "$test_tmp/gh.log" || fail "dedupe should list by the flare label"
! grep -q -- '--search' "$test_tmp/gh.log" || fail "dedupe should not rely on GitHub search"
pass "an open sync issue is not duplicated"

printf 'Release maitri 0.7.5\nReview upstream quattro commits aa..bb for backports\n' >"$test_tmp/titles"
: >"$test_tmp/gh.log"
run_open_issue >/dev/null
grep -q '^issue create' "$test_tmp/gh.log" || fail "no open sync issue should create one"
pass "a missing sync issue is created"

: >"$test_tmp/gh.log"
out=$(run_open_issue 1)
[[ $out == *"would open: Sync the v4.5.0 upstream release"* ]] || fail "dry run should print what it would open" "$out"
! grep -q '^issue create' "$test_tmp/gh.log" || fail "dry run created an issue"
pass "dry run opens nothing"
