echo "Install ori (OpenRouter's agent harness) via mise wrapper"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]]; then
  maitri-mise-install github:OpenRouterLabs/ori-releases ori
fi
