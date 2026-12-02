echo "Set up the Surface Laptop 8 on installs made before its board setup"

# See install/hardware/microsoft/surface-laptop8.sh. It loads the panel and
# keyboard drivers early, installs microsoft-surface-laptop-8-support and copies
# the USB4 router firmware from Windows, then the boot image is rebuilt to pick
# up the drivers, the firmware and the package's hardware IDs. Rerunning the
# setup rewrites the same file and skips what is installed.
rebuild_marker=/var/lib/maitri/migrations/1794380120

if ! maitri-hw-aarch64-qualcomm ||
  ! maitri-hw-match-device-tree microsoft,surface-laptop-8-13p8 microsoft,surface-laptop-8-15; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/microsoft/surface-laptop8.sh"
'

# A marker records the machine-wide rebuild: another user's run must not repeat
# it, while a missing marker still retries an interrupted rebuild.
if [[ ! -e $rebuild_marker ]]; then
  rebuild_log=$(mktemp)
  trap 'rm -f "$rebuild_log"' EXIT
  sudo limine-mkinitcpio 2>&1 | tee "$rebuild_log"

  # limine-mkinitcpio reports a kernel it could not rebuild and still exits 0.
  # That image lacks the early drivers, so the migration stays pending.
  if grep -q 'mkinitcpio failed for kernel' "$rebuild_log"; then
    echo "A boot image was not rebuilt. Fix the error above, then run maitri-migrate again before rebooting." >&2
    exit 1
  fi

  sudo install -Dm644 /dev/null "$rebuild_marker"
  maitri-state set reboot-required
fi
