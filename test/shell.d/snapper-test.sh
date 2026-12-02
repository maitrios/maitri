#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

template="$ROOT/default/snapper/root"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

fake_bin="$test_tmp/bin"
mkdir -p "$fake_bin" "$test_tmp/home"

cat >"$fake_bin/snapper" <<'STUB'
#!/bin/bash
printf 'snapper %s\n' "$*" >>"$TEST_LOG"
STUB
chmod +x "$fake_bin/snapper"

cat >"$fake_bin/systemctl" <<'STUB'
#!/bin/bash
printf 'systemctl %s\n' "$*" >>"$TEST_LOG"
STUB
chmod +x "$fake_bin/systemctl"

<<<<<<< HEAD
cat >"$fake_bin/btrfs" <<'STUB'
#!/bin/bash
printf 'btrfs %s\n' "$*" >>"$TEST_LOG"
[[ $1 == "subvolume" && $2 == "show" ]] && exit 1
[[ $1 == "subvolume" && $2 == "create" ]] && mkdir -p "$3"
exit 0
STUB
chmod +x "$fake_bin/btrfs"

TEST_LOG="$test_tmp/calls.log" \
PATH="$fake_bin:$PATH" \
MAITRI_SNAPPER_CONFIGURE_TEST=1 \
MAITRI_PATH="$ROOT" \
MAITRI_SNAPPER_CONFIG_PATH="$test_tmp/etc/snapper/configs/root" \
MAITRI_SNAPPER_CONF_PATH="$test_tmp/etc/conf.d/snapper" \
  bash -euo pipefail "$ROOT/install/config/snapper.sh" >/dev/null
=======
cat >"$fake_bin/maitri-boot-backend" <<'STUB'
#!/bin/bash
echo "${BOOT_BACKEND:-limine}"
STUB
chmod +x "$fake_bin/maitri-boot-backend"

configure() {
  TEST_LOG="$test_tmp/calls.log" \
  PATH="$fake_bin:$PATH" \
  MAITRI_SNAPPER_CONFIGURE_TEST=1 \
  MAITRI_PATH="$ROOT" \
  MAITRI_SNAPPER_CONFIG_PATH="$test_tmp/etc/snapper/configs/root" \
  MAITRI_SNAPPER_CONF_PATH="$test_tmp/etc/conf.d/snapper" \
    bash -euo pipefail "$ROOT/install/config/snapper.sh" >/dev/null
}

configure
>>>>>>> upstream

cmp -s "$template" "$test_tmp/etc/snapper/configs/root" || fail "snapshot configure installs the maitri Snapper template"
grep -Fx 'SNAPPER_CONFIGS="root"' "$test_tmp/etc/conf.d/snapper" >/dev/null || fail "snapshot configure writes /etc/conf.d/snapper"
grep -Fx 'systemctl disable --now snapper-timeline.timer' "$test_tmp/calls.log" >/dev/null || fail "snapshot configure disables timeline snapshots without a home config"
grep -Fx 'systemctl enable --now snapper-cleanup.timer limine-snapper-sync.service' "$test_tmp/calls.log" >/dev/null || fail "snapshot configure enables cleanup and Limine snapshot sync"
pass "snapshot configure normalizes Snapper policy and services"

<<<<<<< HEAD
# With /home on its own subvolume, maitri adds a timeline-snapshotted home config.
home_template="$ROOT/default/snapper/home"
grep -Fx 'SUBVOLUME="/home"' "$home_template" >/dev/null
grep -Fx 'TIMELINE_CREATE="yes"' "$home_template" >/dev/null
grep -Fx 'TIMELINE_LIMIT_HOURLY="10"' "$home_template" >/dev/null
grep -Fx 'TIMELINE_LIMIT_DAILY="7"' "$home_template" >/dev/null
pass "home Snapper template keeps hourly and daily snapshots"

: >"$test_tmp/calls.log"
rm -rf "$test_tmp/etc"

TEST_LOG="$test_tmp/calls.log" \
PATH="$fake_bin:$PATH" \
MAITRI_SNAPPER_CONFIGURE_TEST=1 \
MAITRI_SNAPPER_HOME_SUBVOLUME_TEST=1 \
MAITRI_SNAPPER_HOME_PATH="$test_tmp/home" \
MAITRI_PATH="$ROOT" \
MAITRI_SNAPPER_CONFIG_PATH="$test_tmp/etc/snapper/configs/root" \
MAITRI_SNAPPER_HOME_CONFIG_PATH="$test_tmp/etc/snapper/configs/home" \
MAITRI_SNAPPER_CONF_PATH="$test_tmp/etc/conf.d/snapper" \
  bash -euo pipefail "$ROOT/install/config/snapper.sh" >/dev/null

cmp -s "$home_template" "$test_tmp/etc/snapper/configs/home" || fail "snapshot configure installs the maitri home Snapper template"
grep -Fx 'SNAPPER_CONFIGS="root home"' "$test_tmp/etc/conf.d/snapper" >/dev/null || fail "snapshot configure registers the home config"
grep -Fx 'systemctl enable --now snapper-timeline.timer' "$test_tmp/calls.log" >/dev/null || fail "snapshot configure enables timeline snapshots for /home"
[[ -d $test_tmp/home/.snapshots ]] || fail "snapshot configure creates the home .snapshots subvolume"
grep -Fx "btrfs subvolume create $test_tmp/home/.snapshots" "$test_tmp/calls.log" >/dev/null || fail "snapshot configure creates .snapshots as a btrfs subvolume"
pass "snapshot configure adds hourly home snapshots when /home is a subvolume"
=======
: >"$test_tmp/calls.log"
BOOT_BACKEND=systemd-boot configure
grep -Fx 'systemctl enable --now snapper-cleanup.timer' "$test_tmp/calls.log" >/dev/null ||
  fail "on systemd-boot, snapshot configure enables cleanup without Limine snapshot sync" "$(cat "$test_tmp/calls.log")"
pass "on systemd-boot, Limine snapshot sync stays off"
>>>>>>> upstream
