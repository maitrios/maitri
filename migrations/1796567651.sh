echo "Show the disk unlock prompt on the HP OmniBook 3 16-ct0 (Snapdragon C1)"

# See install/hardware/hp/fix-hp-omnibook-3-16-ct0-boot.sh. The modules only
# take effect once the boot image is rebuilt, so the done marker goes down after
# the rebuild: a failed rebuild leaves this pending and the next run repeats it.
# The leaf rewrites its own file, so a repeat changes nothing. The marker is
# machine-wide, so a second user's run does nothing.
done_marker=/var/lib/maitri/migrations/1796567651-done

if [[ -e $done_marker ]] || ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match-device-tree hp,omnibook-3-16-ct0; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" \
  bash -euo pipefail "$MAITRI_PATH/install/hardware/hp/fix-hp-omnibook-3-16-ct0-boot.sh"

if ! sudo maitri-boot-rebuild; then
  echo "A boot image was not rebuilt. Fix the error above, then run maitri-migrate again before rebooting." >&2
  exit 1
fi

maitri-state set reboot-required
sudo install -Dm644 /dev/null "$done_marker"
