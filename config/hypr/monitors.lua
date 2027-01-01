-- Fallback rules for displays no hyprmoncfg profile describes. Arrange displays
-- and save profiles with hyprmoncfg (Setup > Monitors, or the Display panel); its
-- generated rules load last from hyprland.lua and override anything here.
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/

-- Monitor scale is Hyprland's scale for the output. It sizes everything
-- Wayland-native, accepts fractions (1.6, 1.75), and applies immediately.
-- "auto" lets Hyprland pick per display.
local maitri_monitor_scale = "auto"
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = maitri_monitor_scale })

-- Configure a specific monitor.
-- hl.monitor({ output = "DP-2", mode = "2560x1440@144", position = "0x0", scale = 1 })

-- Portrait/rotated secondary monitor (transform: 1 = 90°, 3 = 270°).
-- hl.monitor({ output = "DP-2", mode = "preferred", position = "auto", scale = 1, transform = 1 })

-- GDK scale is GDK_SCALE, the factor GTK draws its own UI at. It's what
-- sizes X11/XWayland windows, which maitri leaves unscaled so they stay
-- crisp instead of being stretched by the compositor. GTK only honors whole
-- numbers, so use the nearest integer to the monitor scale, and restart an
-- app for a change to reach it.
local maitri_gdk_scale = 2
hl.env("GDK_SCALE", tostring(maitri_gdk_scale))
