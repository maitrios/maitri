# Setup user theme folder and seed the default only when no theme exists yet.
mkdir -p ~/.config/maitri/themes

if [[ ! -s $HOME/.local/state/maitri/current/theme.name ]]; then
  default_theme=$(maitri-theme-default)
  # iso-chroot and provision-owner both run without a live session to notify.
  if [[ ${MAITRI_SETUP_CONTEXT:-runtime} != "runtime" ]]; then
    MAITRI_THEME_HEADLESS=1 maitri-theme-set "$default_theme"
    rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/net.imput.helium/SingletonLock" \
      ~/.config/{helium,google-chrome,chromium}/SingletonLock
  else
    maitri-theme-set "$default_theme"
  fi
fi
maitri-theme-set-pi --activate
maitri-theme-set-fish
maitri-theme-set-fcitx5 --activate
# A headless theme set skips the retints, so the seeded config would keep its
# default icon theme until the first switch.
maitri-theme-set-qt

mkdir -p ~/.config/btop/themes
ln -snf "$HOME/.local/state/maitri/current/theme/btop.theme" ~/.config/btop/themes/current.theme
