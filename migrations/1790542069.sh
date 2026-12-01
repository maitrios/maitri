echo "Install Hype, the Markdown presentation app"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-pkg-add hype
fi
