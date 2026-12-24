echo "Install OpenRazer on Razer laptops so the keyboard lighting follows the theme"

maitri-hw-razer || exit 0

if maitri-pkg-missing openrazer-driver-dkms && ! pacman -Si -- openrazer-driver-dkms >/dev/null 2>&1; then
  echo "Waiting for openrazer-driver-dkms to reach this machine's package repositories"
  exit 75
fi

# Keep the root hardware setup on trusted system tools even from a dev checkout.
sudo /usr/bin/env PATH=/usr/local/sbin:/usr/local/bin:/usr/bin:/usr/sbin:/bin:/sbin \
  MAITRI_PATH="$MAITRI_PATH" MAITRI_INSTALL_USER="$USER" /bin/bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/razer.sh"
'

# Only lands now if this session already holds the group; otherwise at the first theme change after a reboot.
maitri-theme-set-keyboard-razer
