#!/bin/bash

source "$(dirname "$0")/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mock_bin="$test_tmp/bin"
mkdir -p "$mock_bin" "$test_tmp/home"

cat >"$mock_bin/maitri-done" <<'SH'
#!/bin/bash
[[ $1 == "check" && $2 == "first-run-user" ]]
SH
cat >"$mock_bin/maitri-provision-user" <<'SH'
#!/bin/bash
touch "$MAITRI_TEST_FINALIZE_CALLED"
SH
chmod +x "$mock_bin/maitri-done" "$mock_bin/maitri-provision-user"

finalize_called="$test_tmp/finalize-called"
HOME="$test_tmp/home" PATH="$mock_bin:$PATH" MAITRI_TEST_FINALIZE_CALLED="$finalize_called" \
  bash "$ROOT/bin/maitri-provision-first-run" >"$test_tmp/output"

[[ ! -e $finalize_called ]] || fail "completed first-run exits before any setup step"
grep -F 'First-run already complete' "$test_tmp/output" >/dev/null || fail "completed first-run reports its lifecycle gate"

pass "completed first-run exits at its lifecycle gate"

# The agent invitation is scheduled by the network step and opens the agents panel.
mkdir -p "$test_tmp/checkout/install/user/first-run"
ln -s "$ROOT/install/user/first-run/setup-agent.hook" "$test_tmp/checkout/install/user/first-run/"
touch "$test_tmp/checkout/install/user/first-run/setup-fingerprint.hook"
cat >"$mock_bin/nm-online" <<'SH'
#!/bin/bash
exit 0
SH
cat >"$mock_bin/maitri-default-agent" <<'SH'
#!/bin/bash
:
SH
cat >"$mock_bin/maitri-done" <<'SH'
#!/bin/bash
[[ $1 == "ensure" && $2 == "agent-setup-invitation" ]]
SH
cat >"$mock_bin/maitri-notification-send" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$MAITRI_TEST_CALLS"
SH
cat >"$mock_bin/maitri-i18n" <<'SH'
#!/bin/bash
echo "$1"
SH
chmod +x "$mock_bin/"*
MAITRI_PATH="$test_tmp/checkout" PATH="$mock_bin:$PATH" MAITRI_TEST_CALLS="$test_tmp/notifications" \
  bash -c 'source "$1"; wait' _ "$ROOT/install/user/first-run/wifi.sh"
grep -Fq -- '--exec maitri-shell maitri.agents open' "$test_tmp/notifications" ||
  fail "first run invites a default agent once there is a connection"
pass "first run invites a default agent once there is a connection"

# systemctl enables none of a list when one unit in it is unknown, so a unit
# missing from a build must cost first-run only that unit.
cat >"$mock_bin/systemctl" <<'SH'
#!/bin/bash
[[ ${*: -1} != "$MAITRI_TEST_MISSING_UNIT" ]] || exit 1
printf '%s\n' "$*" >>"$MAITRI_TEST_CALLS"
SH
cat >"$mock_bin/maitri-input-method" <<'SH'
#!/bin/bash
exit 0
SH
cat >"$mock_bin/maitri-hook-install" <<'SH'
#!/bin/bash
echo "hook $*" >>"$MAITRI_TEST_CALLS"
SH
chmod +x "$mock_bin/systemctl" "$mock_bin/maitri-input-method" "$mock_bin/maitri-hook-install"

enable_user_units() {
  rm -f "$test_tmp/calls"
  PATH="$mock_bin:$PATH" MAITRI_TEST_CALLS="$test_tmp/calls" MAITRI_TEST_MISSING_UNIT="$1" \
    bash "$ROOT/install/user/first-run/enable-user-units.sh"
}

enable_user_units no-such-unit || fail "first-run enables its user units"
clean_run=$(<"$test_tmp/calls")
mapfile -t units < <(sed -n 's/^--user enable --no-reload //p' <<<"$clean_run")

for unit in "${units[@]}"; do
  [[ $unit != *" "* ]] || fail "first-run enables each unit on its own" "$unit"
  if enable_user_units "$unit"; then
    fail "first-run reports a unit it could not enable" "$unit"
  fi
  [[ $(<"$test_tmp/calls") == "$(grep -Fvx -e "--user enable --no-reload $unit" -e "--user start $unit" <<<"$clean_run")" ]] ||
    fail "a unit missing from the build costs first-run only that unit" "$unit"
done
(( ${#units[@]} > 1 )) || fail "first-run enables each unit on its own"
pass "a unit missing from the build costs first-run only that unit"
