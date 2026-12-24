# Install OpenRazer on Razer laptops so the keyboard lighting follows the theme.

if maitri-hw-razer; then
  MAITRI_PKG_DEFER=1 maitri-pkg-add openrazer-driver-dkms

  # Only the openrazer group may write the lighting controls. Create the system
  # group up front when openrazer-driver-dkms is deferred so usermod does not need a
  # separate post-flush queue; systemd-sysusers is a no-op once it exists.
  if [[ -n ${MAITRI_INSTALL_USER:-} ]]; then
    groupadd -rf openrazer
    usermod -aG openrazer "$MAITRI_INSTALL_USER"
  else
    mkdir -p /var/lib/maitri/provisioning
    grep -qxF openrazer /var/lib/maitri/provisioning/groups 2>/dev/null || echo openrazer >>/var/lib/maitri/provisioning/groups
  fi
fi
