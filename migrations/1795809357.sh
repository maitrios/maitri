echo "Enable Panel Self Refresh on the Microsoft Surface Pro 11 OLED"

# See install/hardware/microsoft/fix-surface-pro-11-boot.sh. Adds
# msm.psr_enabled=1 to the surface-pro-11 boot drop-in and rebuilds the boot
# image once per machine.
rebuild_marker="${MAITRI_LIMINE_REBUILD_MARKER:-/var/lib/maitri/migrations/1795809357}"

soc_id=/sys/devices/soc0/soc_id

# The SoC check keeps out an LCD (X Plus, SoC 615) install still running the
# OLED tree before the reboot that moves it to its own.
if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match-device-tree microsoft,denali-oled ||
  [[ ! -r $soc_id || $(<"$soc_id") == "615" ]]; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/microsoft/fix-surface-pro-11-boot.sh"
'

if [[ ! -e $rebuild_marker ]]; then
  if ! sudo maitri-boot-rebuild; then
    echo "A boot image was not rebuilt. Fix the error above, then run maitri-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  maitri-state set reboot-required
fi
