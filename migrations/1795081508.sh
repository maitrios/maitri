echo "Remove the retired Direct Boot EFI entry so the machine boots through Limine"

# Setup > Direct Boot needed EFI and efibootmgr, and never ran on Apple Silicon.
[[ -d /sys/firmware/efi ]] || exit 0
maitri-cmd-present efibootmgr || exit 0
maitri-hw-aarch64-apple && exit 0

# Setup > Direct Boot labeled its entry exactly "maitri"; Limine's own is
# "Limine". efibootmgr 18 follows each label with a tab and the device path.
efi_labels=$(efibootmgr | cut -f1)

for boot_num in $(sed -nE 's/^Boot([0-9A-Fa-f]+)\*?[[:space:]]+maitri[[:space:]]*$/\1/p' <<<"$efi_labels"); do
  sudo efibootmgr --bootnum "$boot_num" --delete-bootnum >/dev/null
done

# A DGX Spark that kept Direct Boot left 1790517230 before its rebuild and
# marker, keeping a UKI that Limine now loads with a 20-second firmware delay.
# Finish that rebuild; the marker comes last, so an interrupted one retries.
spark_marker=/var/lib/maitri/migrations/1790517230
if maitri-hw-aarch64-gb10 && maitri-hw-match "NVIDIA_DGX_Spark" && maitri-cmd-present limine-mkinitcpio &&
  [[ ! -e $spark_marker ]]; then
  sudo bash "$MAITRI_PATH/install/hardware/nvidia/dgx-spark-boot.sh"
  sudo limine-mkinitcpio
  sudo install -Dm644 /dev/null "$spark_marker"
fi
