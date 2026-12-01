echo "Replace the Disk Usage TUI with Disktree"

maitri-pkg-add disktree-bin
maitri-pkg-drop dua-cli

rm -f "$HOME/.local/share/applications/Disk Usage.desktop"
if [[ -d $HOME/.local/share/applications ]]; then
  update-desktop-database "$HOME/.local/share/applications"
fi
