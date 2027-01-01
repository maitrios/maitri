echo "Let Chromium use the cameras of Snapdragon laptops through PipeWire"

if maitri-hw-aarch64-qualcomm; then
  source "$MAITRI_PATH/install/hardware/qualcomm/camera.sh"
  maitri-install-camera

  echo "Log out and back in to load the PipeWire camera backend."
fi
