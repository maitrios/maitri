echo "Hold the ASUS Zenbook A16 (UX3607OA) NVMe link at PCIe Gen3 so the disk stops dropping off under load"

# See install/hardware/asus/fix-asus-zenbook-a16-nvme.sh. Rerunning the leaf
# rewrites the same unit, so another user having applied it already is harmless.
if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match "UX3607OA"; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/asus/fix-asus-zenbook-a16-nvme.sh"
'
sudo systemctl start maitri-zenbook-a16-nvme-gen3.service
