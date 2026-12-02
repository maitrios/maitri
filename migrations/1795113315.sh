echo "Restage the current theme so it picks up its packaged background loops"

# 1795093470 installed maitri-themes-loops, but the current theme is a copy
# staged by maitri-theme-set, so its loops only arrive with the next theme
# switch. Refreshing restages it without playing an intro.
theme=$(cat "$HOME/.local/state/maitri/current/theme.name" 2>/dev/null || true)
staged_backgrounds="$HOME/.local/state/maitri/current/theme/backgrounds"
if [[ -n $theme && -d /usr/share/maitri/themes/$theme/backgrounds/loops && -d $staged_backgrounds && ! -d $staged_backgrounds/loops ]]; then
  maitri-theme-refresh
fi
