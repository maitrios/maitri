echo "Install Kimi coding agent mise wrapper"

if [[ ! -f $HOME/.local/state/maitri/preinstalls-removed ]] && maitri-cmd-missing kimi; then
  maitri-mise-install npm:@moonshot-ai/kimi-code kimi
fi
