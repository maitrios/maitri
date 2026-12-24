echo "Draw the default apps' icons as an icon set in the current theme's colors"

# App icons are now an icon set, picked with `maitri icons set` apart from the
# theme, and the default set covers the other apps of a fresh install: Image
# Viewer, Media Player, Disks, Document Viewer and the rest.

# Icon templates of the user's own moved from ~/.config/maitri/themed/icons to
# the set they redraw.
old_templates="$HOME/.config/maitri/themed/icons"
if [[ -d $old_templates ]]; then
  mkdir -p "$HOME/.config/maitri/icons/papercraft"
  find "$old_templates" -maxdepth 1 -name '*.svg.tpl' -exec mv -n -t "$HOME/.config/maitri/icons/papercraft" {} +
  rmdir "$old_templates" 2>/dev/null || true
fi

# Drawing the set here links the new icons in right away, where they would
# otherwise wait for the next theme switch.
maitri-theme-set-icons || true
