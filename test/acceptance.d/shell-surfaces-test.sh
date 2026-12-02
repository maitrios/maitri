#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

open_and_close() {
  local name="$1" plugin="$2" namespace="$3" payload="${4:-}"

  if [[ -n $payload ]]; then
    maitri-shell shell summon "$plugin" "$payload" >/dev/null
  else
    maitri-shell shell summon "$plugin" >/dev/null
  fi

  wait_until "$name opens" 15 layer_present "$namespace"
  sleep 1
  screenshot "success-$name-open"

  maitri-shell shell hide "$plugin" >/dev/null
  wait_until "$name closes" 15 layer_absent "$namespace"
}

# Exercise the optional Quickshell surfaces in this disposable session.
shell_config="$HOME/.config/maitri/shell.json"
shell_config_backup=$(mktemp -d)
if [[ -f $shell_config ]]; then
  cp "$shell_config" "$shell_config_backup/shell.json"
fi
restore_optional_plugins() {
  if [[ -f $shell_config_backup/shell.json ]]; then
    mv "$shell_config_backup/shell.json" "$shell_config"
  else
    rm -f "$shell_config"
  fi
  rmdir "$shell_config_backup"
  maitri-shell shell reloadConfig >/dev/null
}
trap restore_optional_plugins EXIT
for plugin in maitri.menu maitri.clipboard maitri.emojis; do
  [[ $(maitri-shell shell setPluginEnabled "$plugin" true) == "ok" ]] ||
    fail "enable optional shell plugin $plugin"
done

# Search and select an emoji. This covers the picker's UI, not the shortcut
# that opens it.
maitri-shell shell summon maitri.emojis >/dev/null
wait_until "emoji picker opens" 15 layer_on_overlay "maitri-emojis"
wtype "rocket"
sleep 1
screenshot "success-emoji-picker-search"
wtype -k Return
wait_until "emoji picker selection closes" 15 layer_absent "maitri-emojis"

# Seed two clipboard entries, search for the older one, and copy it back out.
clipboard_token="maitri acceptance clipboard $(date +%s)"
printf '%s' "$clipboard_token" | wl-copy
wait_until "clipboard history captures test text" 15 grep -Fq "$clipboard_token" "$HOME/.local/state/maitri/clipboard-history.json"
printf '%s' "clipboard decoy" | wl-copy
sleep 1

maitri-shell shell summon maitri.clipboard >/dev/null
wait_until "clipboard opens" 15 layer_on_overlay "maitri-clipboard"
wtype "$clipboard_token"
wait_until "clipboard search finds test text" 15 screen_contains "maitri acceptance clipboard"
screenshot "success-clipboard-search"
wtype -M shift -k Return -m shift
wait_until "clipboard selection closes" 15 layer_absent "maitri-clipboard"
wait_until "clipboard selection restores test text" 15 bash -c '[[ $(wl-paste --no-newline) == "$1" ]]' _ "$clipboard_token"

# Exercise the system branch without invoking any destructive action.
maitri-shell shell summon maitri.menu '{"menu":"system"}' >/dev/null
wait_until "system menu opens" 15 layer_on_overlay "maitri-menu"
wait_until "system menu content is visible" 15 screen_contains "Shutdown"
screenshot "success-system-menu"
wtype -k Escape
wait_until "system menu closes" 15 layer_absent "maitri-menu"

# Preview both visual selectors and cancel without changing user state. These
# cover thumbnail generation, the image-grid overlay, and current selection.
launch_app "maitri-theme-bg-switcher"
wait_until "background selector opens" 30 layer_on_overlay "maitri-image-selector"
sleep 1
screenshot "success-background-selector"
wtype -k Escape
wait_until "background selector closes" 15 layer_absent "maitri-image-selector"

launch_app "maitri-theme-switcher"
wait_until "theme selector opens" 30 layer_on_overlay "maitri-image-selector"
sleep 1
screenshot "success-theme-selector"
wtype -k Escape
wait_until "theme selector closes" 15 layer_absent "maitri-image-selector"

# Walk the reminder flow through each input screen, but dismiss before it
# schedules a real timer in the test user's session.
maitri-shell shell summon maitri.reminders >/dev/null
wait_until "reminder flow opens" 15 layer_on_overlay "maitri-reminders"
screenshot "success-reminder-01-minutes-prompt"
wtype "5"
sleep 1
screenshot "success-reminder-02-minutes-entered"
wtype -k Return
wait_until "reminder message prompt opens" 15 screen_contains "Reminder message"
screenshot "success-reminder-03-message-prompt"
wtype -k Escape
wait_until "reminder flow closes" 15 layer_absent "maitri-reminders"

# Render a real shell notification and clear it through the notification IPC.
maitri-shell notifications dismissAll >/dev/null
maitri-notification-send "Acceptance notification" "Shell notification rendering" --expire-time=15000
wait_until "notification popup opens" 15 layer_present "maitri-notifications"
wait_until "notification content is visible" 15 screen_contains "Acceptance notification"
screenshot "success-notification-popup"
maitri-shell notifications dismissAll >/dev/null
# The notification surface stays mapped while idle, so wait for the count.
notifications_cleared() { [[ $(maitri-shell notifications count) == "0" ]]; }
wait_until "notification popup closes" 15 notifications_cleared

# Open the dock app grid directly to exercise its launcher loop.
if layer_present "maitri-dock-apps" >/dev/null 2>&1; then
  fail "app launch test starts with app grid closed" "maitri-dock-apps is already open"
fi

if window_present "(?i)pinta" >/dev/null 2>&1; then
  fail "app launch test starts with no Pinta window" "an Pinta window is already open"
fi

cleanup_app_grid() {
  if layer_on_overlay "maitri-dock-apps" >/dev/null 2>&1; then
    wtype -k Escape -k Escape >/dev/null 2>&1 || true
  fi
  close_windows "(?i)pinta"
}
trap 'cleanup_app_grid || true; restore_optional_plugins' EXIT

maitri-shell maitri.dock apps >/dev/null
wait_until "app grid opens" 15 layer_on_overlay "maitri-dock-apps"
sleep 1
screenshot "success-app-grid-open"

wtype "pinta"
sleep 1
screenshot "success-app-grid-search"
wtype -k Return

wait_until "app grid launches the top search hit" 60 window_present "(?i)pinta"
wait_until "app grid closes after launching" 15 layer_absent "maitri-dock-apps"

close_windows "(?i)pinta"
wait_until "Pinta window closes" 30 window_absent "(?i)pinta"
trap restore_optional_plugins EXIT
