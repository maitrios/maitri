echo "Install hey (hey-cli) via mise wrapper"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-mise-install github:basecamp/hey-cli hey
fi
