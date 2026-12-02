-- Frosted glass from the glassy Starship (#14726): whatever is behind a
-- see-through window or shell surface is blurred. maitri-theme-set-glass has
-- the terminals and GTK apps that must ask for that blur do so.
require("default.hypr.glass")()

-- Every window fades as a whole, since most apps draw their backgrounds solid.
-- GTK apps, such as Nautilus, get their blur from the backdrop-filter Glassy
-- adds to the user's gtk.css. Floating workspaces leave their opacity to this.
o.window(".*", { opacity = "0.75 0.75" })

hl.layer_rule({
  match = { namespace = "^(maitri-bar|maitri-menu|maitri-notifications|maitri-osd|maitri-polkit|maitri-reminders|maitri-clipboard|maitri-emojis|maitri-image-selector|maitri-keyboard-panel|maitri-network-qr)$" },
  blur = true,
  ignore_alpha = 0.3,
})
