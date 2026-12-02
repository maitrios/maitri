<<<<<<< HEAD
o.bind("SUPER + SPACE", "Launcher", "maitri-launch-vicinae")
o.bind("SUPER + ALT + SPACE", "maitri menu", "maitri-menu toggle root")
o.bind("SUPER + CTRL + E", "Emojis", "maitri-menu-emoji")
o.bind("SUPER + CTRL + C", "Capture menu", "maitri-menu toggle capture")
o.bind("SUPER + CTRL + O", "Toggle menu", "maitri-menu toggle toggle")
o.bind("SUPER + CTRL + H", "Hardware menu", "maitri-menu toggle hardware")
o.bind("SUPER + SHIFT + code:201", "maitri menu", "maitri-menu toggle root")
o.bind("SUPER + ESCAPE", "System menu", "maitri-menu toggle system")
o.bind("XF86PowerOff", "Power menu", "maitri-menu toggle system", { locked = true })
o.bind("SUPER + K", "Keybindings", "maitri-launch-vicinae vicinae://launch/@maitrios/maitri/keybindings")
=======
local keyboard = require("default.hypr.keyboard")

o.bind("SUPER + SPACE", "maitri menu", { menu = "root" })
o.bind("SUPER + ALT + SPACE", "Apps", { ipc = "maitri.dock.apps" })
o.bind("SUPER + CTRL + E", "Emojis", { panel = "maitri.emojis" })
o.bind("SUPER + CTRL + C", "Capture menu", { menu = "capture" })
o.bind("SUPER + CTRL + O", "Toggle menu", { menu = "toggle" })
o.bind("SUPER + CTRL + H", "Hardware menu", { menu = "hardware" })
o.bind("SUPER + SHIFT + code:201", "maitri menu", { menu = "root" })
o.bind("SUPER + ESCAPE", "System menu", { menu = "system" })
o.bind("XF86PowerOff", "Power menu", { menu = "system" }, { locked = true })
o.bind("SUPER + K", "Keybindings", { menu = "learn.keybindings" })
>>>>>>> upstream
o.bind("SUPER + ALT + K", "Tmux keybindings", "maitri-menu-tmux-keybindings")
o.bind("SUPER + CTRL + K", "Herdr keybindings", "maitri-menu-herdr-keybindings")
o.bind("SUPER + CTRL + Q", "Calculator", { launch = "gnome-calculator", focus = "^org.gnome.Calculator$" })
o.bind("XF86Calculator", "Calculator", { launch = "gnome-calculator", focus = "^org.gnome.Calculator$" })

o.bind_toggle("SUPER + SHIFT + SPACE", "Toggle top bar", "bar")
o.bind("SUPER + CTRL + SPACE", "Background switcher", "maitri-launch-vicinae vicinae://launch/@maitrios/maitri/background-picker")
o.bind("SUPER + SHIFT + CTRL + SPACE", "Theme menu", "maitri-launch-vicinae vicinae://launch/@maitrios/maitri/theme-picker")
o.bind("SUPER + BACKSPACE", "Toggle transparency on a window", "maitri-hyprland-window-transparency-toggle")
o.bind("SUPER + SHIFT + BACKSPACE", "Toggle window gaps", "maitri-hyprland-window-gaps-toggle")
o.bind("SUPER + CTRL + BACKSPACE", "Toggle single-window square aspect", "maitri-hyprland-window-single-square-aspect-toggle")
o.bind_toggle("SUPER + CTRL + ALT + F", "Toggle full screen desktop", "fullscreen-desktop")

-- xkbcommon names the comma keysym "comma"; the upper-case "COMMA" does not match.
o.bind("SUPER + comma", "Dismiss, invoke, or focus last notification", { ipc = "notifications.act" })
o.bind("SUPER + SHIFT + comma", "Dismiss all notifications", { ipc = "notifications.dismissAll" })
o.bind("SUPER + CTRL + comma", "Control notifications with the keyboard", { ipc = "notifications.keyboard" })
o.bind("SUPER + ALT + comma", "Dismiss last notification", { ipc = "notifications.dismissOne" })
o.bind("SUPER + SHIFT + ALT + comma", "Open notification history", { ipc = "notifications.showHistory" })
o.bind("SUPER + CTRL + ALT + comma", "Toggle silencing notifications", { ipc = "notifications.toggleDnd" })

o.bind_toggle("SUPER + CTRL + I", "Toggle locking on idle", "idle")
o.bind_toggle("SUPER + CTRL + N", "Toggle nightlight", "nightlight")
o.bind("switch:on:Lid Switch", nil, "maitri-system-lid-close", { locked = true })
<<<<<<< HEAD
-- Apple Silicon reports its lid through the SMC, under its own switch name.
o.bind("switch:on:Apple SMC power/lid events", nil, "maitri-system-lid-close", { locked = true })
=======
o.bind("switch:off:Lid Switch", nil, "maitri-system-lid-open", { locked = true })
-- Apple Silicon reports its lid through the SMC, under its own switch name.
o.bind("switch:on:Apple SMC power/lid events", nil, "maitri-system-lid-close", { locked = true })
o.bind("switch:off:Apple SMC power/lid events", nil, "maitri-system-lid-open", { locked = true })
-- ChromeOS EC laptops (Googlebooks, Chromebooks) report their lid through cros_ec_buttons.
o.bind("switch:on:cros_ec_buttons", nil, "maitri-system-lid-close", { locked = true })
o.bind("switch:off:cros_ec_buttons", nil, "maitri-system-lid-open", { locked = true })
>>>>>>> upstream

o.bind("PRINT", "Screenshot", "maitri-capture-screenshot")
o.bind("SUPER + CTRL + ALT + C", "Screenshot", "maitri-capture-screenshot")
o.bind("SUPER + SHIFT + CTRL + ALT + C", "Screenrecording with no audio", "maitri-capture-screenrecording")
o.bind("ALT + PRINT", "Screenrecording", "maitri-capture-screenrecording --stop-recording || maitri-menu toggle trigger.capture.screenrecord")
o.bind("SUPER + ALT + code:34", "Make webcam overlay smaller", "maitri-capture-webcam-resize smaller")
o.bind("SUPER + ALT + code:35", "Make webcam overlay larger", "maitri-capture-webcam-resize larger")
o.bind("SUPER + PRINT", "Color picker", "pkill hyprpicker || hyprpicker -a")
o.bind("SUPER + CTRL + PRINT", "Extract text (OCR) from screenshot", "maitri-capture-text")

-- Keyboard control for the slurp region picker (see maitri-capture-region).
-- The binds are enabled exactly as long as a selection layer is on screen
-- (slurp opens one per monitor), so they cannot leak or get stuck.
-- They are disabled rather than unbound, since Hyprland's unbind() removes every
-- bind on the chord, the user's own included. Without descriptions, the
-- keybindings menu leaves them out.
local selection_layers = 0
local selection_keys = {
  ["RETURN"] = "--take-window",
  ["CTRL + RETURN"] = "--take-fullscreen",
  ["TAB"] = "--select-window next",
  ["CTRL + TAB"] = "--select-window prev",
  ["LEFT"] = "--select-window left",
  ["RIGHT"] = "--select-window right",
  ["UP"] = "--select-window up",
  ["DOWN"] = "--select-window down",
}
local selection_binds = {}

-- Any unbind of the chord expires the handle, and Hyprland 0.56 dereferences an
-- expired handle in every method but tostring().
local function selection_bind_alive(keybind)
  return keybind ~= nil and tostring(keybind) ~= "HL.Keybind(expired)"
end

hl.on("layer.opened", function(layer)
  if layer.namespace == "selection" then
    selection_layers = selection_layers + 1
    if selection_layers == 1 then
      for keys, mode in pairs(selection_keys) do
        if not selection_bind_alive(selection_binds[keys]) then
          selection_binds[keys] = hl.bind(keys, hl.dsp.exec_cmd("maitri-capture-region " .. mode))
        end
        selection_binds[keys]:set_enabled(true)
      end
    end
  end
end)

hl.on("layer.closed", function(layer)
  if layer.namespace == "selection" and selection_layers > 0 then
    selection_layers = selection_layers - 1
    if selection_layers == 0 then
      for _, keybind in pairs(selection_binds) do
        if selection_bind_alive(keybind) then
          keybind:set_enabled(false)
        end
      end
    end
  end
end)

o.bind("SUPER + CTRL + S", "Share", { menu = "share" })

o.bind("SUPER + CTRL + " .. keyboard.key("PERIOD"), "Transcode", "maitri-transcode")

o.bind("SUPER + CTRL + R", "Set reminder", { menu = "reminder-set" })
o.bind("SUPER + CTRL + ALT + R", "Show reminders", "maitri-reminder show")
o.bind("SUPER + SHIFT + CTRL + R", "Clear reminders", "maitri-reminder clear")

o.bind("SUPER + CTRL + ALT + T", "Show time", "maitri-notification-time")
o.bind("SUPER + CTRL + ALT + B", "Show battery remaining", "maitri-notification-battery")
o.bind("SUPER + CTRL + ALT + W", "Toggle weather", "maitri-notification-weather")

o.bind("SUPER + SHIFT + CTRL + A", "Agent", "maitri-agent --pick")
o.bind("SUPER + CTRL + A", "Audio", { panel = "maitri.audio" })
o.bind("SUPER + CTRL + B", "Bluetooth", { panel = "maitri.bluetooth" })
o.bind("SUPER + CTRL + D", "Display", { panel = "maitri.display" })
o.bind("SUPER + CTRL + ALT + D", "Calendar", { panel = "maitri.clock" })
o.bind("SUPER + CTRL + ALT + E", "World clock", { panel = "maitri.elsewhen" })
o.bind("SUPER + CTRL + W", "Network", { panel = "maitri.network" })
o.bind("SUPER + CTRL + P", "Power", { panel = "maitri.power" })
<<<<<<< HEAD
o.bind("SUPER + CTRL + T", "Activity", { tui = "btop" })
=======
o.bind("SUPER + CTRL + X", "Agents", { panel = "maitri.agents" })
o.bind("SUPER + SHIFT + T", "Activity", { tui = "btop" })
>>>>>>> upstream

-- The letters above name a panel; the numbers count them. 1 is the leftmost
-- panel in the bar's right section, and a widget with no panel of its own (the
-- tray) is not counted, so the number matches the icon a user would point at.
-- A bar with fewer panels than this leaves the tail of the range doing nothing.
for panel = 1, 9 do
  o.bind(
    "SUPER + CTRL + code:" .. tostring(panel + 9),
    "Bar panel " .. panel,
    { panel_at = "right:" .. panel }
  )
end

o.bind("SUPER + CTRL + Z", "Zoom in", function()
  local zoom = hl.get_config("cursor.zoom_factor") or 1
  hl.config({ cursor = { zoom_factor = zoom + 1 } })
end)

o.bind("SUPER + CTRL + ALT + Z", "Reset zoom", function()
  hl.config({ cursor = { zoom_factor = 1 } })
end)

o.bind("SUPER + CTRL + L", "Lock system", "maitri-system-lock")
