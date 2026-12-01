echo "Install basecamp (basecamp-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-mise-install github:basecamp/basecamp-cli basecamp
fi
