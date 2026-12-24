echo "Open Slack with its own launcher again, now that Slack theme sync is gone"

# Theme sync replaced Slack's launcher with one that runs maitri-launch-slack,
# which no longer exists. Slack 4.53 refuses the debugging pipe it relied on.
override="$HOME/.local/share/applications/slack.desktop"
if [[ -f $override ]] && grep -qE '^Exec=maitri-launch-slack( |$)' "$override"; then
  if [[ -f $override.before-maitri ]]; then
    mv "$override.before-maitri" "$override"
  else
    rm "$override"
  fi
  update-desktop-database "${override%/*}"
fi
rm -rf "$HOME/.local/state/maitri/slack"
