#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

if grep -rlE '^(Path[A-Za-z]+|DirectoryNotEmpty)=.*/usr/share/maitri/migrations' "$ROOT/default/systemd/user" >/dev/null 2>&1; then
  fail "a user unit watches the migration directory again; the notifier must stay login-only"
fi
pass "no unit watches the migration directory, so package updates cannot trigger the notifier"

# hyprmoncfgd owns monitor config on maitri, so a fresh install needs both the
# package and its daemon.
first_run_units="$ROOT/install/user/first-run/enable-user-units.sh"
grep -F 'hyprmoncfgd.service' "$first_run_units" >/dev/null ||
  fail "first-run leaves hyprmoncfgd off, so nothing applies monitor profiles on hotplug, lid or resume"
grep -Fx 'hyprmoncfg' "$ROOT/install/maitri-base.packages" >/dev/null ||
  fail "new installs do not get hyprmoncfg"
pass "new installs ship hyprmoncfg with its daemon enabled"

# Hyprland lives in session.slice/wayland-wm@hyprland.desktop.service. Marking
# any ancestor of that as a kill candidate puts the compositor back in the
# victim pool, which is the crash this whole thing exists to prevent.
oomd_slice="$ROOT/default/systemd/user/app.slice.d/10-oomd.conf"
candidates=$(grep -rlE '^ManagedOOM(MemoryPressure|Swap)=kill' "$ROOT/default/systemd" "$ROOT/etc/systemd" 2>/dev/null || true)
[[ $candidates == "$oomd_slice" ]] ||
  fail "systemd-oomd kill candidacy must be set on app.slice and nowhere else: $candidates"
pass "only user app scopes are systemd-oomd kill candidates"
