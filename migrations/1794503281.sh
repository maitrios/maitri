echo "Give Snapdragon power profiles a CPU frequency floor for bursty work"

# See bin/maitri-powerprofiles-floor. Another user's run has already enabled
# the service, so it is only started.
if ! maitri-hw-aarch64-qualcomm; then
  exit 0
fi

if [[ ! -e /etc/systemd/system/maitri-powerprofiles-floor.service ]]; then
  sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
    source "$MAITRI_PATH/install/hardware/qualcomm/powerprofiles-floor.sh"
  '
fi

sudo systemctl start maitri-powerprofiles-floor.service
