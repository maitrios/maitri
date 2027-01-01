echo "Install Fantasi, the image maker"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  if maitri-pkg-missing fantasi && ! pacman -Si -- fantasi >/dev/null 2>&1; then
    echo "Waiting for Fantasi to reach this machine's package repositories"
    exit 75
  fi
  maitri-pkg-add fantasi
fi
