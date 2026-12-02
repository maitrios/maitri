#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

lid_close="$ROOT/bin/maitri-system-lid-close"
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

# closed/docked are the two facts logind uses to decide whether a lid close
# suspends, so each scenario pins them and records what the lid handler did.
setup_scenario() {
  scenario_dir="$tmpdir/$1"
  mock_bin="$scenario_dir/bin"
  call_log="$scenario_dir/calls"
  mkdir -p "$mock_bin"
  : >"$call_log"

  local closed="$2" docked="$3" passwordless="${4:-1}"

  cat >"$mock_bin/maitri-hw-laptop-closed" <<SH
#!/bin/bash
exit $closed
SH
  cat >"$mock_bin/maitri-hw-external-monitors" <<SH
#!/bin/bash
exit $docked
SH
<<<<<<< HEAD
  cat >"$mock_bin/maitri-system-lock" <<SH
=======
  cat >"$mock_bin/maitri-setup-security-passwordless-login" <<SH
#!/bin/bash
exit $passwordless
SH
  for command in maitri-system-lock maitri-hyprland-monitor-clamshell; do
    cat >"$mock_bin/$command" <<SH
>>>>>>> upstream
#!/bin/bash
echo maitri-system-lock >>"\$CALL_LOG"
SH
  chmod +x "$mock_bin"/*
}

run_lid_close() {
  CALL_LOG="$call_log" PATH="$mock_bin:$PATH" "$lid_close"
  mapfile -t calls <"$call_log"
}

# An undocked lid close is about to suspend, and logind's inhibitor window is a
# timer rather than a promise, so the lock has to start now instead of waiting
# for PrepareForSleep.
setup_scenario undocked 0 1
run_lid_close

[[ ${calls[*]} == "maitri-system-lock" ]] ||
  fail "undocked lid close locks the session and does nothing else" "calls: ${calls[*]}"
pass "undocked lid close locks the session and does nothing else"

# A docked lid close is clamshell mode: logind leaves the machine awake and the
# session stays in use on the external display, so locking it would be wrong.
# hyprmoncfgd turns the laptop panel off.
setup_scenario docked 0 0
run_lid_close

(( ${#calls[@]} == 0 )) ||
  fail "docked lid close leaves the session and displays alone" "calls: ${calls[*]}"
pass "docked lid close leaves the session and displays alone"

# Hyprland can replay a switch binding when the lid is already open, and an
# open lid must never lock the machine the user is sitting at.
setup_scenario open 1 1
run_lid_close

(( ${#calls[@]} == 0 )) ||
  fail "an open lid never locks the session" "calls: ${calls[*]}"
pass "an open lid never locks the session"

# The lid handler runs from a Hyprland binding, so a failing lock must not make
# the handler itself fail.
setup_scenario failing_lock 0 1
cat >"$mock_bin/maitri-system-lock" <<'SH'
#!/bin/bash
echo maitri-system-lock >>"$CALL_LOG"
exit 1
SH
chmod +x "$mock_bin/maitri-system-lock"
run_lid_close || fail "a failing lock does not fail the lid handler"
pass "a failing lock does not fail the lid handler"

<<<<<<< HEAD
grep -F 'MAITRI_ACPI_LID_PATH:-/proc/acpi/button/lid}' "$ROOT/bin/maitri-hw-laptop-closed" >/dev/null &&
  grep -F '"$acpi_lid"/*/state' "$ROOT/bin/maitri-hw-laptop-closed" >/dev/null ||
  fail "the lid helper reads the ACPI lid state"
pass "the lid helper reads the ACPI lid state"

utilities="$ROOT/default/hypr/bindings/utilities.lua"
grep -F 'switch:on:Lid Switch", nil, "maitri-system-lid-close"' "$utilities" >/dev/null ||
  fail "closing the lid runs the lid handler"
! grep -F 'switch:off:Lid Switch' "$utilities" >/dev/null ||
  fail "opening the lid is left to hyprmoncfgd"
pass "closing the lid locks, and hyprmoncfgd handles the displays"
=======
[[ ${calls[1]} == "maitri-hyprland-monitor-clamshell" ]] ||
  fail "a failing lock still reconciles displays" "calls: ${calls[*]}"
pass "a failing lock still reconciles displays"

# When passwordless login is active, an undocked lid close skips locking so
# waking from sleep stays passwordless, while still reconciling displays.
setup_scenario passwordless_login 0 1 0
run_lid_close

[[ ${calls[*]} != *maitri-system-lock* ]] ||
  fail "undocked lid close does not lock when passwordless login is active" "calls: ${calls[*]}"
pass "undocked lid close does not lock when passwordless login is active"

[[ ${calls[0]} == "maitri-hyprland-monitor-clamshell" ]] ||
  fail "undocked lid close with passwordless login still reconciles displays" "calls: ${calls[*]}"
pass "undocked lid close with passwordless login still reconciles displays"

# Lid open: wakes via the lock service when locked, falls back to
# maitri-system-wake when unlocked or unreachable, retries a briefly stale
# closed reading (logind lag on non-ACPI laptops), and never wakes while closed.
lid_open="$ROOT/bin/maitri-system-lid-open"

setup_lid_open() {
  setup_scenario "open_$1" "$2" 1
  local shell_reply="${3-ok}" shell_exit="${4:-0}"

  cat >"$mock_bin/maitri-shell" <<SH
#!/bin/bash
echo "maitri-shell \$*" >>"\$CALL_LOG"
[[ -n "$shell_reply" ]] && printf '%s\n' "$shell_reply"
exit $shell_exit
SH
  cat >"$mock_bin/maitri-system-wake" <<'SH'
#!/bin/bash
echo maitri-system-wake >>"$CALL_LOG"
SH
  chmod +x "$mock_bin/maitri-shell" "$mock_bin/maitri-system-wake"
}

run_lid_open() {
  CALL_LOG="$call_log" PATH="$mock_bin:$PATH" "$lid_open"
  mapfile -t calls <"$call_log"
}

setup_lid_open locked 1 ok 0
run_lid_open
[[ ${calls[0]:-} == "maitri-shell lock wake" && ${calls[*]} != *maitri-system-wake* ]] ||
  fail "locked lid open wakes through the lock service" "calls: ${calls[*]}"
pass "locked lid open wakes through the lock service"

setup_lid_open unlocked 1 unlocked 0
run_lid_open
[[ ${calls[1]:-} == "maitri-system-wake" ]] ||
  fail "unlocked lid open falls back to maitri-system-wake" "calls: ${calls[*]}"
pass "unlocked lid open falls back to maitri-system-wake"

setup_lid_open unreachable 1 "" 1
run_lid_open
[[ ${calls[1]:-} == "maitri-system-wake" ]] ||
  fail "lid open falls back to maitri-system-wake when maitri-shell fails" "calls: ${calls[*]}"
pass "lid open falls back to maitri-system-wake when maitri-shell fails"

setup_lid_open stale_closed 0 ok 0
cat >"$mock_bin/maitri-hw-laptop-closed" <<SH
#!/bin/bash
if [[ ! -f "$scenario_dir/checked" ]]; then
  touch "$scenario_dir/checked"
  exit 0
fi
exit 1
SH
chmod +x "$mock_bin/maitri-hw-laptop-closed"
run_lid_open
[[ ${calls[0]:-} == "maitri-shell lock wake" ]] ||
  fail "lid open retries a briefly stale closed reading before skipping wake" "calls: ${calls[*]}"
pass "lid open retries a briefly stale closed reading before skipping wake"

setup_lid_open closed 0 ok 0
run_lid_open
[[ ${calls[0]:-} == "maitri-hyprland-monitor-clamshell" && ${calls[*]} != *maitri-shell* && ${calls[*]} != *maitri-system-wake* ]] ||
  fail "replayed lid-open while closed reconciles displays without waking" "calls: ${calls[*]}"
pass "replayed lid-open while closed reconciles displays without waking"
>>>>>>> upstream
