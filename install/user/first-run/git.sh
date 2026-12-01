# An upgrade, or a run of maitri-setup-git, can have set the identity already.
if [[ -z $(git config --global user.name) || -z $(git config --global user.email) ]]; then
  maitri-notification-send -u critical -g  "$(maitri-i18n firstRun.gitTitle)" "$(maitri-i18n firstRun.gitBody)" \
    --exec maitri-launch-floating-terminal-with-presentation maitri-setup-git
fi
