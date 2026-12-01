echo "Install Monologue, the webcam recorder"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-pkg-add monologue
fi
