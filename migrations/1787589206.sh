echo "Require signed packages from the maitri repository"

# The [maitri] repo predates the maitri packaging key, so existing installs
# carry a SigLevel override that also accepts unsigned packages. Packages are
# signed now, so drop the override and let the repo inherit the global
# SigLevel = Required DatabaseOptional like every other repo. Machine-wide and
# self-detecting, so another user's rerun no-ops.
maitri_sig_override='SigLevel = Optional TrustAll'

if [[ -f /etc/pacman.conf ]] &&
  sed -n '/^\[maitri\]/,/^\[/p' /etc/pacman.conf | grep -qxF "$maitri_sig_override"; then
  # Requiring signatures with an untrusted packaging key would fail every
  # maitri transaction, including the one that could repair it.
  # maitri-update-keyring checks the key's trust itself, so it is called
  # unconditionally rather than repeating that check here.
  maitri-update-keyring

  sudo sed -i "/^\[maitri\]/,/^\[/{/^$maitri_sig_override$/d}" /etc/pacman.conf
fi
