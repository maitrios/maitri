echo "Keep the Local Models plugin off for existing installs, as on new ones"

shell_json="${XDG_CONFIG_HOME:-$HOME/.config}/maitri/shell.json"

# Write through a symlink, so a shell.json a dotfile manager links in stays linked.
if [[ -L $shell_json ]]; then
  shell_json=$(readlink -f "$shell_json")
fi

# Without a shell.json the shell runs the defaults, which already leave it off.
[[ -f $shell_json ]] || exit 0

if ! jq -e 'type == "object" and ((.disabledPlugins // []) | type) == "array"' "$shell_json" >/dev/null 2>&1; then
  echo "Skipping: $shell_json isn't plain JSON with a disabledPlugins list. Add \"maitri.local-models\" to disabledPlugins to keep Local Models off."
  exit 0
fi

if jq -e '(.disabledPlugins // []) | index("maitri.local-models") != null' "$shell_json" >/dev/null; then
  exit 0
fi

tmp=$(mktemp "$shell_json.XXXXXX")
jq '.disabledPlugins = ((.disabledPlugins // []) + ["maitri.local-models"])' "$shell_json" >"$tmp"
chmod --reference="$shell_json" "$tmp"
mv "$tmp" "$shell_json"
