# Toasts stack newest-on-top, so the theme invitation goes first to sit below
# the keybindings one.
maitri-notification-send -u critical -g 󰸌 "$(maitri-i18n firstRun.themeTitle)" \
  "$(maitri-i18n firstRun.themeBody)" \
  --exec maitri-shell shell summon maitri.image-picker '{"source":"themes"}'

# The catalog entry holds a real newline, not a literal \n: the card renders the
# body as it arrives, and elides past three lines.
maitri-notification-send -u critical -g  "$(maitri-i18n firstRun.keybindingsTitle)" \
  "$(maitri-i18n firstRun.keybindingsBody)" \
  --exec maitri-menu-keybindings
