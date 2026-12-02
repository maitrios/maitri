echo "Switch NVIDIA machines on linux-maitri from DKMS to prebuilt NVIDIA modules"

# linux-maitri-nvidia-open ships the modules built with each kernel, so
# kernel updates no longer compile them. It only covers linux-maitri, so a
# machine with another kernel installed (1789325478 kept the previous one for
# recovery) stays on DKMS. One transaction with --ask 4 so pacman accepts
# replacing the conflicting nvidia-open-dkms in place.
if maitri-pkg-present nvidia-open-dkms linux-maitri &&
  [[ $(cat /usr/lib/modules/*/pkgbase 2>/dev/null | sort -u) == "linux-maitri" ]]; then
  sudo pacman -S --noconfirm --ask 4 linux-maitri-nvidia-open
fi
