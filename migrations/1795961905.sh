echo "Name the Zoom window in its launcher so titlebars show its icon"

desktop_file=$HOME/.local/share/applications/Zoom.desktop
if [[ -f $desktop_file ]] && grep -q '^Exec=maitri-webapp-handler-zoom' "$desktop_file" && ! grep -q '^StartupWMClass=' "$desktop_file"; then
  printf 'StartupWMClass=%s\n' "$(maitri-webapp-window-class https://app.zoom.us/wc/home)" >>"$desktop_file"
fi
