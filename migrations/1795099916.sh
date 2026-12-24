echo "Put the camera and video settings back into the browser flags of Snapdragon laptops"

# A browser installed or refreshed since those were set up got a fresh flags
# file without them. Chrome and Chromium then list no camera and decode video
# on the CPU.
if maitri-hw-aarch64-qualcomm; then
  maitri-install-camera
  maitri-install-video-decode
fi
