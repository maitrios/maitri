# Install OpenRazer on Razer laptops so the keyboard lighting follows the theme.

if maitri-hw-razer; then
  # --ask 4 lets pacman replace a hand-installed openrazer-driver-dkms, which conflicts.
  if maitri-pkg-present openrazer-driver-dkms; then
    pacman -S --noconfirm --needed --ask 4 linux-maitri-openrazer openrazer-driver
  else
    MAITRI_PKG_DEFER=1 maitri-pkg-add linux-maitri-openrazer openrazer-driver
  fi

  # Only the openrazer group may write the lighting controls. Create the system
  # group up front when openrazer-driver is deferred so usermod does not need a
  # separate post-flush queue; systemd-sysusers is a no-op once it exists.
  if [[ -n ${MAITRI_INSTALL_USER:-} ]]; then
    groupadd -rf openrazer
    usermod -aG openrazer "$MAITRI_INSTALL_USER"
  else
    mkdir -p /var/lib/maitri/provisioning
    grep -qxF openrazer /var/lib/maitri/provisioning/groups 2>/dev/null || echo openrazer >>/var/lib/maitri/provisioning/groups
  fi
fi
