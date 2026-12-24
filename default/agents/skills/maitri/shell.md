# maitri Shell: Bar, Widgets, and Idle

Read this before changing the status bar layout, notifications, built-in
widgets, or idle/lock behavior. Writing a new plugin or widget, or the QML of
a cloned one, follows the maitri-make-plugin skill.

The bar, dock, notification daemon, settings panel, and assorted overlays all
run inside a single long-running Quickshell process (logged in the journal as
`maitri-shell`). The `maitri-shell` command is its IPC client.

```
~/.config/maitri/shell.json             # User overrides: bar, plugins, idle
~/.config/maitri/plugins/<plugin-id>/   # User-owned shell plugins
$MAITRI_PATH/config/maitri/shell.json  # Canonical defaults
```

The shell hot-reloads `shell.json` on save — no restart needed for layout
changes. `idle.screensaver` and `idle.lock` are seconds since user idle began.

**Commands:** `maitri restart shell`, `maitri refresh shell`

## Bar Layout

Use the `maitri bar` group to move and manage widgets:

```bash
maitri bar position [top|bottom|left|right]
maitri bar background [opaque|glassy|none|cycle]
maitri bar move maitri.clock --section right
maitri bar put maitri.keyboard-layout --after maitri.clock   # Add a widget
maitri bar set maitri.clock format "dddd h:mm AP"             # A widget's own option (here a 12-hour clock)
maitri bar get maitri.clock format
maitri bar reset                                               # Back to the built-in bar
maitri toggle bar [on|off]                                     # Hide or show it (on hides)
```

For layout edits beyond what the commands cover, edit the bar configuration
in `~/.config/maitri/shell.json`; it hot-reloads on save.

`bar.layout` has five sections, in the order they run along the bar: `left`,
`centerBegin`, `center`, `centerEnd`, and `right`, plus `tray`, drawn inside
the tray's drawer. `center` is a box in the middle of the bar whose widgets
are centered as one group; `centerBegin` and `centerEnd` hang off its two
edges. Put a widget beside the clock in `centerBegin` or `centerEnd`, not in
`center`, or the clock moves off center.

## Dock

The dock shows on every workspace. As it comes (`first-app`), it is out while the workspace is empty and hidden until the pointer reaches its edge once the workspace has a window; `always` keeps it out and `hidden` keeps it hidden. `off` turns it off. Its pinned apps are desktop ids (`dock.pinned` in `shell.json`):

```bash
maitri dock position [top|bottom|left|right]
maitri dock visibility [always|first-app|hidden|off]
maitri dock pin folio
maitri dock unpin folio
maitri refresh dock                 # back to the default settings and pinned apps
```

## Customizing Built-In Plugins and Widgets

To customize a built-in bar widget, never edit `$MAITRI_PATH/shell/plugins/` or `/usr/share/maitri-plugins/`, which holds packaged plugins such as Mail.
Clone it into the user plugin directory instead:

```bash
maitri plugin clone maitri.workspaces
# Edit ~/.config/maitri/plugins/<username>.workspaces/; saved changes reload automatically.
```

Cloning switches the bar to the cloned copy (e.g. `<username>.workspaces`),
which is yours to edit and survives updates. Follow the maitri-make-plugin
skill for the QML you write in it.

Saving a file anywhere under `~/.config/maitri/plugins/` reloads plugin code
automatically. If a change somehow fails to apply, force a reload with
`maitri-shell shell reloadPlugins`.

## Idle and Lock

Set `idle.screensaver` and `idle.lock` in `~/.config/maitri/shell.json`,
in seconds since user idle began. Example: "lock after ten minutes" means
setting `idle.lock` to `600`.
