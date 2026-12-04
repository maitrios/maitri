echo "Keep Panel Replay on for the HP ZBook Ultra G3a 16 display fix"

# See install/hardware/hp/fix-hp-zbook-ultra-g3a-display.sh. Migration
# 1795285870 wrote amdgpu.dcdebugmask=0x402; only the stutter bit (0x2) fixes
# the glitches, so the leaf now writes 0x2. The drop-in's contents can't tell
# whether the boot image has caught up: 1795285870 skips its rebuild for a
# second user and writes 0x2 without rebuilding. So this rebuilds once per
# machine on its own marker, which is only set after the rebuild succeeds.
rebuild_marker="${MAITRI_LIMINE_REBUILD_MARKER:-/var/lib/maitri/migrations/1795348551}"

if ! maitri-hw-x86 || ! maitri-hw-match "ZBook Ultra G3a 16"; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/hp/fix-hp-zbook-ultra-g3a-display.sh"
'

# A marker records the machine-wide rebuild: another user's run must not repeat
# it, while a missing marker still retries a failed or interrupted rebuild.
if [[ ! -e $rebuild_marker ]]; then
  # A failed rebuild leaves the old option in the boot image, so the
  # migration stays pending.
  if ! sudo maitri-boot-rebuild; then
    echo "A boot image was not rebuilt. Fix the error above, then run maitri-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  maitri-state set reboot-required
fi
