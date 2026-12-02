echo "Install Flowtunes, endless music in the genre you pick"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-pkg-add flowtunes
fi
