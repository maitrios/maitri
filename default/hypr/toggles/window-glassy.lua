-- Frosted glass from the glassy Starship (#14726): whatever is behind a
-- see-through window or shell surface is blurred. Terminals get the see-through
-- background itself from maitri-theme-set-glass, which keeps their text crisp.
require("default.hypr.glass")()

-- GTK apps fade as a whole, since GTK draws their backgrounds solid, and get
-- their blur from the backdrop-filter Glassy adds to the user's gtk.css.
o.window("org\\.gnome\\.Nautilus", { opacity = "0.75 0.75" })

hl.layer_rule({
  match = { namespace = "^(maitri-bar|maitri-menu|maitri-notifications|maitri-osd|maitri-polkit|maitri-reminders|maitri-clipboard|maitri-emojis|maitri-image-selector|maitri-keyboard-panel|maitri-network-qr)$" },
  blur = true,
  ignore_alpha = 0.3,
})
