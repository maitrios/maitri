#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

source "$SHELL_TEST_DIR/fixtures/sudo-boundary-test.sh"
test_tmp="$boundary_tmp"
package_root="$SUDO_TEST_ROOT"
copy_boundary_file bin/maitri-channel-set
# Stands in for the script(1) log the switch starts, which would carry stderr to stdout.
export MAITRI_UPDATE_LOGGED=1
python3 - "$SUDO_TEST_ROOT/bin/maitri-channel-set" "$package_root" <<'PYTHON'
import sys
from pathlib import Path
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("/usr/share/maitri", sys.argv[2]))
PYTHON

stub_bin="$SUDO_TEST_ROOT/bin"
log_file="$test_tmp/channel.log"
mkdir -p "$stub_bin" "$test_tmp/home"

write_stub() {
  local name="$1"
  local body="$2"

  rm -f "$stub_bin/$name"
  cat >"$stub_bin/$name" <<<"$body"
  chmod +x "$stub_bin/$name"
}

write_stub maitri-refresh-pacman '#!/bin/bash
printf "refresh" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
'

write_stub sudo '#!/bin/bash
printf "sudo" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
'

/usr/bin/cp "$stub_bin/sudo" "$SUDO_TEST_ROOT/mock/sudo"

write_stub maitri-dev-unlink '#!/bin/bash
printf "unlink" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
'

write_stub maitri-state '#!/bin/bash
printf "state" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
'

write_stub maitri-update '#!/bin/bash
printf "update" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\tMAITRI_PATH=%s" "$MAITRI_PATH" >>"$MAITRI_CHANNEL_TEST_LOG"
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
printf "path-at-update\t%s\n" "$PATH" >>"$MAITRI_CHANNEL_TEST_LOG"
'

write_stub gum '#!/bin/bash
printf "gum" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
exit 0
'

write_stub git '#!/bin/bash
printf "git" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
if [[ $1 == "ls-remote" && -n ${MAITRI_TEST_GIT_PRIVATE:-} ]]; then
  exit 128
fi
if [[ $1 == "clone" ]]; then
  dest="${@: -1}"
  /usr/bin/cp -a "$SUDO_TEST_ROOT" "$dest"
  mkdir -p "$dest/.git" "$dest/shell"
fi
'

write_stub maitri-dev-link '#!/bin/bash
printf "link" >>"$MAITRI_CHANNEL_TEST_LOG"
for arg in "$@"; do printf "\t%s" "$arg" >>"$MAITRI_CHANNEL_TEST_LOG"; done
printf "\n" >>"$MAITRI_CHANNEL_TEST_LOG"
'

write_stub maitri-version-channel '#!/bin/bash
printf "%s\n" "${MAITRI_TEST_VERSION_CHANNEL:-unknown}"
'

write_stub pacman '#!/bin/bash
[[ $1 == "-Q" ]] || exit 1
shift
case "${MAITRI_TEST_PACKAGES:-}" in
  stable) [[ $* == "maitri maitri-settings" ]] ;;
  dev) [[ $* == "maitri-dev maitri-settings-dev" ]] ;;
  *) exit 1 ;;
esac
'

run_channel() {
  : >"$log_file"
  MAITRI_CHANNEL_TEST_LOG="$log_file" \
    MAITRI_PATH="${MAITRI_TEST_PATH:-$package_root}" \
    HOME="$test_tmp/home" \
    PATH="${MAITRI_TEST_PATH_PREFIX:+$MAITRI_TEST_PATH_PREFIX:}$stub_bin:$ROOT/bin:$PATH" \
    "${MAITRI_TEST_PATH:-$package_root}/bin/maitri-channel-set" "$@"
}

assert_log_line() {
  local expected="$1"
  local description="$2"

  grep -Fx -- "$expected" "$log_file" >/dev/null || fail "$description" "$(cat "$log_file")"
  pass "$description"
}

assert_usage_rejected() {
  local description="$1"
  shift

  if run_channel "$@" >"$test_tmp/usage.out" 2>&1; then
    fail "$description"
  fi
  [[ $(<"$test_tmp/usage.out") == "Usage: maitri-channel-set [stable|edge|dev]" ]] ||
    fail "$description (usage output)" "$(cat "$test_tmp/usage.out")"
  if [[ -s $log_file ]]; then
    fail "$description (invoked helpers)" "$(cat "$log_file")"
  fi
  pass "$description"
}

assert_usage_rejected "missing channel argument exits non-zero, prints usage, and invokes no helpers"
assert_usage_rejected "extra channel arguments exit non-zero, print usage, and invoke no helpers" edge extra

run_channel stable
assert_log_line $'refresh\tstable' "stable refreshes the stable pacman channel"
assert_log_line $'sudo\tenv\tMAITRI_UPDATE_PACMAN=1\tpacman\t-S\t--needed\t--noconfirm\t--ask\t4\tmaitri\tmaitri-settings' "stable installs stable maitri packages"
assert_log_line $'unlink\t--no-reboot' "stable restores the package-backed maitri path without an early reboot prompt"
assert_log_line $'update\t-y\tMAITRI_PATH='"$package_root" "stable runs the normal update pipeline from the package-backed path"
if grep -q $'^state\tset\treboot-required$' "$log_file"; then
  fail "stable does not require reboot when already package-backed" "$(cat "$log_file")"
fi
pass "stable does not require reboot when already package-backed"

active_checkout="$test_tmp/active-checkout"
/usr/bin/cp -a "$package_root" "$active_checkout"
# A dev-linked login has the checkout's bin first on PATH, here twice and once
# with a trailing slash.
MAITRI_TEST_PATH="$active_checkout" MAITRI_TEST_PATH_PREFIX="$active_checkout/bin:$active_checkout/bin/:$active_checkout/bin" run_channel edge
assert_log_line $'refresh\tedge' "edge refreshes the edge pacman channel"
assert_log_line $'sudo\tenv\tMAITRI_UPDATE_PACMAN=1\tpacman\t-S\t--needed\t--noconfirm\t--ask\t4\tmaitri-dev\tmaitri-settings-dev' "edge installs development maitri packages"
assert_log_line $'unlink\t--no-reboot' "edge unlinks dev without an early reboot prompt"
assert_log_line $'state\tset\treboot-required' "edge marks reboot required when leaving dev"
assert_log_line $'update\t-y\tMAITRI_PATH='"$package_root" "edge runs the normal update pipeline from the package-backed path"
[[ $(grep -E $'^(unlink|state|update)\t' "$log_file") == $'unlink\t--no-reboot\nstate\tset\treboot-required\nupdate\t-y\tMAITRI_PATH='"$package_root" ]] ||
  fail "edge defers the reboot prompt until the update restart stage" "$(cat "$log_file")"
if grep -E $'^path-at-update\t' "$log_file" | grep -Fq "$active_checkout/bin"; then
  fail "leaving dev hands the update a PATH without the unlinked checkout" "$(cat "$log_file")"
fi
pass "leaving dev hands the update a PATH without the unlinked checkout"
pass "edge defers the reboot prompt until the update restart stage"

checkout="$test_tmp/home/maitri"
mkdir -p "$checkout"
if run_channel dev >"$test_tmp/occupied.out" 2>"$test_tmp/occupied.err"; then
  fail "dev refuses to use an occupied non-checkout path"
fi

grep -q "already exists and is not a git checkout" "$test_tmp/occupied.err" || fail "dev explains occupied checkout paths" "$(cat "$test_tmp/occupied.err")"
if grep -Fx $'refresh\tedge' "$log_file" >/dev/null; then
  fail "dev validates checkout path before changing packages" "$(cat "$log_file")"
fi
pass "dev refuses occupied non-checkout paths before package changes"

rmdir "$checkout"

# maitrios/maitri is private to k7 members: with no GitHub sign-in in git, dev
# says how to get one before anything changes.
if MAITRI_TEST_GIT_PRIVATE=1 run_channel dev >"$test_tmp/private.out" 2>"$test_tmp/private.err"; then
  fail "dev stops when git can't read maitrios/maitri"
fi
grep -q "gh auth login" "$test_tmp/private.err" || fail "dev says to sign in to GitHub" "$(cat "$test_tmp/private.err")"
if grep -E $'^(git\tclone|link|refresh)' "$log_file" >/dev/null; then
  fail "dev changes nothing without a GitHub sign-in" "$(cat "$log_file")"
fi
pass "dev asks for a GitHub sign-in before cloning a private maitrios/maitri"
run_channel dev
assert_log_line $'gum\tconfirm\t--default=false\tSwitch to dev channel?' "dev asks for confirmation"
assert_log_line $'refresh\tedge' "dev refreshes the edge pacman channel"
assert_log_line $'sudo\tenv\tMAITRI_UPDATE_PACMAN=1\tpacman\t-S\t--needed\t--noconfirm\t--ask\t4\tmaitri-dev\tmaitri-settings-dev' "dev installs development maitri packages"
assert_log_line $'git\tclone\t--filter=blob:none\thttps://github.com/maitrios/maitri.git\t'"$checkout" "dev clones the source checkout to ~/maitri"
assert_log_line $'link\t'"$checkout"$'\t--no-reboot' "dev links ~/maitri without an early reboot prompt"
assert_log_line $'state\tset\treboot-required' "dev defers the reboot prompt to the update pipeline"
assert_log_line $'update\t-y\tMAITRI_PATH='"$checkout" "dev runs the normal update pipeline from the source checkout"
[[ $(grep -E '^(git|link|state|refresh|sudo|update)' "$log_file") == $'git\tls-remote\thttps://github.com/maitrios/maitri.git\tHEAD\ngit\tclone\t--filter=blob:none\thttps://github.com/maitrios/maitri.git\t'"$checkout"$'\nlink\t'"$checkout"$'\t--no-reboot\nstate\tset\treboot-required\nrefresh\tedge\nsudo\tenv\tMAITRI_UPDATE_PACMAN=1\tpacman\t-S\t--needed\t--noconfirm\t--ask\t4\tmaitri-dev\tmaitri-settings-dev\nupdate\t-y\tMAITRI_PATH='"$checkout" ]] ||
  fail "dev activates the checkout before changing or updating packages" "$(cat "$log_file")"
pass "dev activates the checkout before changing or updating packages"

MAITRI_TEST_PATH="$checkout" run_channel stable
assert_log_line $'unlink\t--no-reboot' "switching from dev to stable unlinks without an early reboot prompt"
assert_log_line $'state\tset\treboot-required' "switching from dev to stable marks reboot required"

run_channel dev
if grep -q $'^git\tclone\t' "$log_file"; then
  fail "dev reuses an existing checkout" "$(cat "$log_file")"
fi
assert_log_line $'link\t'"$checkout"$'\t--no-reboot' "switching back to dev links ~/maitri"
pass "switching back to dev reuses the existing ~/maitri checkout"

current_channel() {
  MAITRI_TEST_VERSION_CHANNEL="$1" \
    MAITRI_TEST_PACKAGES="$2" \
    MAITRI_PATH="$3" \
    PATH="$stub_bin:$ROOT/bin:$PATH" \
    "$ROOT/bin/maitri-channel-current"
}

[[ $(current_channel stable stable /usr/share/maitri) == "stable" ]] || fail "current channel detects stable"
pass "current channel detects stable"

[[ $(current_channel edge dev /usr/share/maitri) == "edge" ]] || fail "current channel detects package-backed edge"
pass "current channel detects package-backed edge"

[[ $(current_channel edge dev "$test_tmp/dev-checkout") == "dev" ]] || fail "current channel detects dev from MAITRI_PATH"
pass "current channel honors a dev link outside ~/maitri"
