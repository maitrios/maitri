echo "Install Signed, the PDF signing app"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-pkg-add signed
fi
