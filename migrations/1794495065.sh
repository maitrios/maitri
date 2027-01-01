echo "Add Terminal and Browser to the app launcher"

# Only these two, so apps the user removed from the launcher stay removed.
mkdir -p ~/.local/share/applications
cp "$MAITRI_PATH/applications/maitri-terminal.desktop" "$MAITRI_PATH/applications/maitri-browser.desktop" ~/.local/share/applications/
update-desktop-database ~/.local/share/applications
maitri-theme-set-icons || true
