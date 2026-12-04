# The NVIDIA N1x laptop's on-package GPU (10de:2e06) is handled by
# install/hardware/n1x.sh: whether the GPU may drive the panel depends on the
# system firmware and on the DKMS build, and there are no 32-bit libraries.
if maitri-hw-aarch64-n1x; then
  echo "NVIDIA N1x platform detected; GPU driver policy is owned by hardware/n1x.sh"
elif maitri-hw-nvidia; then
  has_gsp=0
  PACKAGES=()
  if maitri-hw-nvidia-gsp; then
    has_gsp=1
    PACKAGES=(nvidia-open-dkms nvidia-utils)
    if maitri-hw-x86; then
      PACKAGES+=(lib32-nvidia-utils)
    fi
    PACKAGES+=(libva-nvidia-driver)
  elif maitri-hw-nvidia-without-gsp; then
    PACKAGES=(nvidia-580xx-dkms nvidia-580xx-utils)
    if maitri-hw-x86; then
      PACKAGES+=(lib32-nvidia-580xx-utils)
    fi
  fi

  if (( ${#PACKAGES[@]} == 0 )); then
    echo "No compatible driver for your NVIDIA GPU. See: https://wiki.archlinux.org/title/NVIDIA"
    return 0
  fi

  # Fresh installs already have the kernel headers. Keep installing them for
  # existing x86 systems that run hardware setup with a supported kernel.
  KERNEL_PACKAGE=$(pacman -Qqs '^linux(-zen|-lts|-hardened|-t2|-ptl)?$' | head -1 || true)
  if [[ -n $KERNEL_PACKAGE ]]; then
    PACKAGES+=("$KERNEL_PACKAGE-headers")
  fi

  # Local models run in Podman, which reaches the GPU through the CDI spec the
  # container toolkit writes.
  PACKAGES+=(nvidia-container-toolkit)

  MAITRI_PKG_DEFER=1 maitri-pkg-add "${PACKAGES[@]}"

  # Dynamic Boost raises mobile RTX power ceilings above the firmware fallback
  # (e.g. 95 W -> 175 W); NVDA0820 is the ACPI NVPCF device it talks to, so
  # gating on it keeps nvidia-powerd off desktops and unsupported laptops.
  if (( has_gsp )) && maitri-battery-present &&
    compgen -G "/sys/bus/acpi/devices/NVDA0820:*" >/dev/null; then
    if [[ -n ${MAITRI_PKG_QUEUE_FILE:-} && -n ${MAITRI_SERVICE_QUEUE_FILE:-} ]]; then
      printf '%s\n' nvidia-powerd.service >>"$MAITRI_SERVICE_QUEUE_FILE"
    else
      systemctl enable nvidia-powerd.service
    fi
  fi

  # Per-session Hyprland NVIDIA env vars are handled by default/hypr/nvidia.lua.

  # Configure modprobe for early KMS
  mkdir -p /etc/modprobe.d
  cat > /etc/modprobe.d/nvidia.conf <<'EOF'
options nvidia_drm modeset=1
EOF

  # Configure mkinitcpio for early loading
  mkdir -p /etc/mkinitcpio.conf.d
  cat > /etc/mkinitcpio.conf.d/nvidia.conf <<'EOF'
MODULES+=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)
EOF
fi
