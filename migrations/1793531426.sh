echo "Keep GB10 CPU cores out of deep idle states whose wakeup latency the firmware understates"

# See install/hardware/gb10/cpuidle.sh, which sets up new installs the same way.
maitri-hw-aarch64-gb10 || exit 0

sudo bash "$MAITRI_PATH/install/hardware/gb10/cpuidle.sh"
