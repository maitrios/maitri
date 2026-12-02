echo "Install OpenRazer on Razer laptops so the keyboard lighting follows the theme"

maitri-hw-razer && maitri-pkg-present linux-maitri || exit 0

# The modules only install next to the kernel they were built with.
installed=$(pacman -Q linux-maitri | cut -d' ' -f2)
offered=$(pacman -Si linux-maitri-openrazer 2>/dev/null | grep -o 'linux-maitri=[^ ]*' || true)

if [[ $offered != "linux-maitri=$installed" ]] || ! pacman -Si openrazer-driver &>/dev/null; then
  echo "Waiting for linux-maitri-openrazer $installed to reach this machine's packages"
  exit 75
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" MAITRI_INSTALL_USER="$USER" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/razer.sh"
'

# Only lands now if this session already holds the group; otherwise at the first theme change after a reboot.
maitri-theme-set-keyboard-razer
