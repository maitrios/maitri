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

# Search and select an emoji. This covers the picker's UI, not the shortcut
# that opens it.
maitri-menu-emoji >/dev/null
wait_until "emoji picker opens" 15 layer_present "vicinae"
wtype "rocket"
sleep 1
screenshot "success-emoji-picker-search"
wtype -k Return
wait_until "emoji picker selection closes" 15 layer_absent "vicinae"

# Seed two clipboard entries, search for the older one, and verify it appears in search.
clipboard_token="maitri acceptance clipboard $(date +%s)"
printf '%s' "$clipboard_token" | wl-copy
sleep 1
printf '%s' "clipboard decoy" | wl-copy
sleep 1

maitri-menu-clipboard >/dev/null
wait_until "clipboard opens" 15 layer_present "vicinae"
wtype "$clipboard_token"
wait_until "clipboard search finds test text" 15 screen_contains "maitri acceptance clipboard"
screenshot "success-clipboard-search"
maitri-menu close
wait_until "clipboard history closes" 15 layer_absent "vicinae"

# Exercise the system branch without invoking any destructive action.
maitri-menu summon system >/dev/null
wait_until "system menu opens" 15 layer_present "vicinae"
wait_until "system menu content is visible" 15 screen_contains "Shutdown"
screenshot "success-system-menu"
wtype -k Escape
wait_until "system menu closes" 15 layer_absent "vicinae"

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

# The Apps route opens Vicinae's own search.
if layer_present "vicinae"; then
  fail "app launch test starts with Vicinae closed" "Vicinae is already open"
fi

if window_present "(?i)localsend"; then
  fail "app launch test starts with no LocalSend window" "a LocalSend window is already open"
fi

cleanup_launcher() {
  maitri-menu close >/dev/null 2>&1 || true
  close_windows "(?i)localsend"
}
trap cleanup_launcher EXIT

maitri-menu summon apps >/dev/null
wait_until "Vicinae opens" 15 layer_present "vicinae"
screenshot "success-apps-menu-open"

wtype "localsend"
wait_until "LocalSend appears in search" 15 screen_contains "LocalSend"
screenshot "success-apps-menu-search"
wtype -k Return

wait_until "Vicinae launches the top search hit" 60 window_present "(?i)localsend"
wait_until "Vicinae closes after launching" 15 layer_absent "vicinae"

close_windows "(?i)localsend"
wait_until "LocalSend window closes" 30 window_absent "(?i)localsend"
trap - EXIT
