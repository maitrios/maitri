echo "Hide the dock until the pointer reaches its edge, unless workspaces float by default"

# The dock only used to show on floating workspaces, so a desktop that tiles by
# default never had one in the way. It now shows on every workspace, so there
# it stays hidden, and a desktop that floats by default keeps it out until the
# first app opens. A visibility already chosen stays, as does autohide, which
# the dock reads as hidden.
config_file="$HOME/.config/maitri/shell.json"
if [[ -s $config_file ]] && jq -e '.dock.visibility != null or .dock.autohide == true' "$config_file" >/dev/null 2>&1; then
  exit 0
fi

if [[ $(maitri-hyprland-workspace-layout-default) == "floating" ]]; then
  maitri-dock visibility first-app
else
  maitri-dock visibility hidden
fi
