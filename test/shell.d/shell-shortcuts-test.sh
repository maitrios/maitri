#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command lua

shortcuts="$ROOT/default/maitri/shortcuts"

# Load the helpers and every default binding against a stub hl, and print one
# line per binding: "global <name>" for a global shortcut, "exec <command>" for
# a command, then its description.
list_bindings() {
  HOME="$(mktemp -d)" MAITRI_PATH="$ROOT" lua - <<'LUA'
package.path = os.getenv("MAITRI_PATH") .. "/?.lua;" .. package.path

local function proxy()
  return setmetatable({}, {
    __index = function(self, key)
      local value = proxy()
      rawset(self, key, value)
      return value
    end,
    __call = function()
      return {}
    end,
  })
end

local dsp = proxy()
rawset(dsp, "global", function(name) return { global = name } end)
rawset(dsp, "exec_cmd", function(command) return { exec = command } end)

hl = setmetatable({
  dsp = dsp,
  bind = function(keys, dispatcher, opts)
    local kind, target = "other", ""
    if type(dispatcher) == "table" and dispatcher.global then
      kind, target = "global", dispatcher.global
    elseif type(dispatcher) == "table" and dispatcher.exec then
      kind, target = "exec", dispatcher.exec
    end
    print(kind .. "\t" .. target .. "\t" .. ((opts or {}).description or ""))
  end,
}, {
  __index = function()
    return function() return {} end
  end,
})

require("default.hypr.helpers")

o.bind("A", "unlisted menu", { menu = "theme" })
o.bind("B", "unlisted menu", { menu = "setup.power" })
o.bind("C", "listed panel", { panel = "maitri.display" })
o.bind("D", "unlisted panel", { panel = "maitri.wifiqr" })
o.bind("E", "listed audio", { audio = "raise" })
o.bind("F", "unlisted audio", { audio = "+1" })
o.bind("I", "listed brightness", { brightness = "raise" })
o.bind("G", "listed ipc", { ipc = "media.next" })
o.bind("H", "unlisted ipc", { ipc = "media.sourceNext" })
o.bind("J", "listed dotted ipc", { ipc = "maitri.dock.apps" })
o.bind("K", "unlisted dotted ipc", { ipc = "maitri.dock.refresh" })
o.bind("L", "listed panel_at", { panel_at = "right:1" })
o.bind("M", "unlisted panel_at", { panel_at = "left:9" })

for _, file in ipairs({ "utilities", "clipboard", "media" }) do
  dofile(os.getenv("MAITRI_PATH") .. "/default/hypr/bindings/" .. file .. ".lua")
end
LUA
}

bindings=$(list_bindings)

expect_binding() {
  local expected="$1"
  local message="$2"
  grep -Fxq "$expected" <<<"$bindings" || fail "$message: $(grep -F "$(cut -f3 <<<"$expected")" <<<"$bindings")"
}

# maitri's menu is Vicinae, not the shell's disabled menu plugin, so the
# shortcuts list names no menu route and every menu binding runs maitri-menu.
! grep -q '^menu ' "$shortcuts" || fail "shortcuts list no menu route while the shell's menu plugin is disabled"
expect_binding $'exec\tmaitri-menu toggle \'theme\'\tunlisted menu' "a menu route runs maitri-menu"
expect_binding $'exec\tmaitri-menu toggle \'setup.power\'\tunlisted menu' "an unlisted menu route falls back to the command"
expect_binding $'global\tmaitri:panel.maitri.display\tlisted panel' "a listed panel binds its global shortcut"
expect_binding $'exec\tmaitri-shell shell toggle \'maitri.wifiqr\'\tunlisted panel' "an unlisted panel falls back to the command"
expect_binding $'global\tmaitri:audio.raise\tlisted audio' "a listed volume key binds its global shortcut"
expect_binding $'exec\tmaitri-audio-output-volume \'+1\'\tunlisted audio' "an unlisted volume step falls back to the script"
expect_binding $'global\tmaitri:brightness.raise\tlisted brightness' "a listed brightness key binds its global shortcut"
expect_binding $'global\tmaitri:ipc.media.next\tlisted ipc' "a listed IPC call binds its global shortcut"
expect_binding $'exec\tmaitri-shell \'media\' \'sourceNext\'\tunlisted ipc' "an unlisted IPC call falls back to maitri-shell"
expect_binding $'global\tmaitri:ipc.maitri.dock.apps\tlisted dotted ipc' "a listed dotted IPC target binds its global shortcut"
expect_binding $'exec\tmaitri-shell \'maitri.dock\' \'refresh\'\tunlisted dotted ipc' "an unlisted dotted IPC target splits target and method"
expect_binding $'global\tmaitri:panelAt.right:1\tlisted panel_at' "a listed positional bar panel binds its global shortcut"
expect_binding $'exec\tmaitri-shell -q shell togglePanelAt \'left\' \'9\'\tunlisted panel_at' "an unlisted positional bar panel falls back to maitri-shell"
expect_binding $'global\tmaitri:ipc.notifications.keyboard\tControl notifications with the keyboard' "Super+Ctrl+comma reaches notifications.keyboard as a global shortcut"
expect_binding $'global\tmaitri:ipc.notifications.toggleDnd\tToggle silencing notifications' "Super+Ctrl+Alt+comma reaches notifications.toggleDnd as a global shortcut"
expect_binding $'exec\tmaitri-menu-emoji\tEmojis' "the emoji shortcut opens Vicinae"
expect_binding $'exec\tmaitri-menu-clipboard\tClipboard manager' "the clipboard shortcut opens Vicinae"
pass "shell bindings use global shortcuts only for what the shell registers"

# Every default binding that toggles a listed panel goes through its
# shortcut, and none toggles one through a command any more. Menu bindings run
# maitri-menu (Vicinae).
! grep -E $'^exec\tmaitri-shell shell toggle ' <<<"$bindings" | grep -v $'\tunlisted ' ||
  fail "default bindings toggle panels through global shortcuts"
# The helper quotes the fallback's arguments, so this matches the form it writes.
! grep -E $'^exec\tmaitri-shell \'media\' ' <<<"$bindings" | grep -v $'\tunlisted ' ||
  fail "default media keys reach the media service through global shortcuts"
pass "default bindings reach panels and the media service through global shortcuts"

# The shell and the helpers both read this list, so every line is a kind and a target.
while IFS= read -r line; do
  [[ -z $line || $line == \#* ]] && continue
  [[ $line =~ ^(menu|panel|panelAt|audio|brightness|ipc)\ [^[:space:]]+$ ]] || fail "shortcuts lines are a kind and a target: $line"
  if [[ $line == ipc\ * ]]; then
    [[ $line =~ ^ipc\ (media|notifications|maitri\.dock)\.[A-Za-z]+$ ]] || fail "ipc shortcuts name a mapped target and method: $line"
  elif [[ $line == panelAt\ * ]]; then
    [[ $line =~ ^panelAt\ (left|center|right):[1-9][0-9]*$ ]] || fail "panelAt shortcuts name a bar section and 1-based position: $line"
  fi
done <"$shortcuts"
pass "shortcuts lines name a kind and a target"

# Every default menu binding target is a real menu route.
run_node_test <<'JS'
const fs = require('fs')
const menu = requireFromRoot('shell/plugins/menu/MenuModel.js')
const entries = menu.parseMenuJsonc(fs.readFileSync(path.join(root, 'default/maitri/maitri-menu.jsonc'), 'utf8'))
const items = {}
const order = []
for (const entry of entries) { items[entry.id] = entry; order.push(entry.id) }
items.root = items.root || { id: 'root' }

const lines = fs.readFileSync(path.join(root, 'default/maitri/shortcuts'), 'utf8').split('\n')
for (const line of lines) {
  const match = /^menu (\S+)$/.exec(line)
  if (!match) continue
  const route = match[1]
  assert(route === 'root' || items[menu.resolveRoute(items, order, route)], `shortcut menu route resolves: ${route}`)
}
JS
pass "every shortcut menu route resolves in the menu"
