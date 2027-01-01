# Snapdragon cameras run through libcamera, which apps reach through
# PipeWire's libcamera backend.

if maitri-hw-aarch64-qualcomm; then
  maitri-pkg-add pipewire-libcamera
fi
