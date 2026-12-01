echo "Install cf (Cloudflare CLI) via mise wrapper"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-mise-install npm:cf cf
fi
