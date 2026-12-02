# Install Vulkan drivers matching detected GPU hardware
# (NVIDIA Vulkan is handled by nvidia.sh via nvidia-utils)

PACKAGES=()

if maitri-hw-pci --class 03 8086:*; then
  PACKAGES+=(vulkan-intel)
fi
if maitri-hw-pci --class 03 1002:*; then
  PACKAGES+=(vulkan-radeon)
fi
if maitri-hw-pci --class 03 106b:*; then
  PACKAGES+=(vulkan-asahi)
fi

# Adreno GPUs are platform devices, so lspci never sees them.
if maitri-hw-aarch64-qualcomm; then
  PACKAGES+=(vulkan-freedreno)
fi

if (( ${#PACKAGES[@]} > 0 )); then
  MAITRI_PKG_DEFER=1 maitri-pkg-add "${PACKAGES[@]}"
fi
