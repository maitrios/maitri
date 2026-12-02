# Setup user theme folder and seed the default only when no theme exists yet.
mkdir -p ~/.config/maitri/themes

# A theme made for this computer comes first, then the one the region names (docs/regions.md).
default_theme=$(maitri-theme-default)

if [[ ! -s $HOME/.local/state/maitri/current/theme.name ]]; then
  # iso-chroot and provision-owner both run without a live session to notify.
  if [[ ${MAITRI_SETUP_CONTEXT:-runtime} != "runtime" ]]; then
<<<<<<< HEAD
    MAITRI_THEME_HEADLESS=1 maitri-theme-set "Amethyst"
    rm -f ~/.config/chromium/SingletonLock # otherwise archiso owns the Chromium singleton
  else
    maitri-theme-set "Amethyst"
=======
    MAITRI_THEME_HEADLESS=1 maitri-theme-set "$default_theme"
    rm -f ~/.config/google-chrome/SingletonLock ~/.config/chromium/SingletonLock # otherwise archiso owns the browser singleton
  else
    maitri-theme-set "$default_theme"
>>>>>>> upstream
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
