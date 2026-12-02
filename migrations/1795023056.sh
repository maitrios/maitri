echo "Install Fantasi, the image maker"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-pkg-add fantasi
fi
