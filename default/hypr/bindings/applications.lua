local keyboard = require("default.hypr.keyboard")

-- Essential application bindings.
o.bind("SUPER + RETURN", "Terminal", o.launch_terminal())
o.bind("SUPER + SHIFT + RETURN", "Browser", { maitri = "browser" })
o.bind("SUPER + SHIFT + F", "File manager", { maitri = "files" })
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { maitri = "files-cwd" })
o.bind("SUPER + SHIFT + B", "Browser", { maitri = "browser" })
o.bind("SUPER + SHIFT + ALT + B", "Browser (private)", { maitri = "browser --private" })
o.bind("SUPER + SHIFT + N", "Editor", { maitri = "editor" })

if o.preinstalled_bindings_enabled() then
  -- Bindings for preinstalled maitri applications, TUIs, and web apps.
  o.bind("SUPER + ALT + RETURN", "Tmux", { maitri = "terminal-tmux" })
  o.bind("SUPER + CTRL + RETURN", "Herdr", { maitri = "terminal-herdr" })
<<<<<<< HEAD
  o.bind("SUPER + SHIFT + M", "Music", { maitri = "spotify" })
=======
  o.bind("SUPER + SHIFT + Q", "Calculator", "omacalc")
  o.bind("XF86Calculator", "Calculator", "omacalc")
  o.bind("SUPER + SHIFT + ALT + M", "Music TUI", { tui = "cliamp", focus = true })
>>>>>>> upstream
  if o.cmd_present("lazydocker") then
    o.bind("SUPER + SHIFT + D", "Docker", { tui = "maitri-launch-docker-tui" })
  end
  o.bind("SUPER + SHIFT + O", "Obsidian", { launch = "obsidian", focus = "^obsidian$" })
<<<<<<< HEAD
  o.bind("SUPER + SHIFT + SLASH", "Passwords", { maitri = "1password" })

  o.bind("SUPER + SHIFT + Y", "YouTube", { webapp = "https://youtube.com/" })
  o.bind("SUPER + SHIFT + ALT + G", "GitHub", { webapp = "https://github.com/", focus = true })
  o.bind("SUPER + SHIFT + ALT + I", "Figma", { webapp = "https://www.figma.com/", focus = true })
  o.bind("SUPER + SHIFT + ALT + D", "Discord", { webapp = "https://discord.com/channels/@me", focus = true })
=======
  o.bind("SUPER + SHIFT + W", "Omawrite", { launch = "omawrite" })
  o.bind("SUPER + SHIFT + " .. keyboard.key("SLASH"), "Passwords", { maitri = "1password" })

  -- Hotkeys for apps and web apps whose services depend on the region
  -- (docs/regions.md).
  require("default.hypr.require_optional").module("default.hypr.bindings.regions." .. o.region())
>>>>>>> upstream
end
