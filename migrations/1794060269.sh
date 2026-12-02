echo "Quiet the efivarfs mount error Snapdragon laptops print at boot"

# See install/hardware/qualcomm/initramfs.sh. The boot image picks the hook up
# the next time it is rebuilt, which every kernel update does; the message is
# harmless until then, so this does not rebuild it now.
if ! maitri-hw-aarch64-qualcomm; then
  exit 0
fi

# Another user's run already wrote it.
if [[ -f /etc/initcpio/install/maitri-quiet-efivars ]] &&
  grep -Fqx "HOOKS+=(maitri-quiet-efivars)" /etc/mkinitcpio.conf.d/qualcomm-platform.conf 2>/dev/null; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/qualcomm/initramfs.sh"
'
