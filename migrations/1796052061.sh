echo "Enable nvidia-powerd Dynamic Boost on supported NVIDIA laptops"

if maitri-hw-aarch64-n1x || ! maitri-hw-nvidia-gsp || ! maitri-battery-present ||
  ! compgen -G "/sys/bus/acpi/devices/NVDA0820:*" >/dev/null; then
  exit 0
fi

if [[ ! -f /usr/lib/systemd/system/nvidia-powerd.service ]]; then
  exit 0
fi

state=$(systemctl is-enabled nvidia-powerd.service 2>/dev/null || true)
case $state in
  enabled | enabled-runtime | masked | masked-runtime) exit 0 ;;
esac

sudo systemctl enable --now nvidia-powerd.service
