---
name: maitri
description: >
<<<<<<< HEAD
  REQUIRED for end-user customization of Linux desktop, window manager, or system config.
  Use when editing ANY file in ~/.config/, ~/.config/hypr/, ~/.config/maitri/,
  ~/.config/alacritty/, ~/.config/foot/, ~/.config/kitty/, or ~/.config/ghostty/.
  Triggers: Hyprland, window rules, window behavior, animations, keybindings, monitors, hyprmoncfg, gaps, borders,
  blur, opacity, maitri-shell, bar, widgets, terminal config, themes, fonts, background,
  night light, idle, lock screen, screenshots, screen recording, reminders, layer rules, workspace
  settings, display config, appearance changes, and user-facing maitri commands. Excludes maitri
  source development through `maitri dev link` workflows.
=======
  REQUIRED for end-user customization of an maitri desktop, and when editing ANY file in ~/.config/
  (hypr, maitri, alacritty, foot, kitty, ghostty). Triggers: Hyprland, keybindings, monitors, window
  rules, gaps, borders, blur, opacity, animations, workspaces, the bar, dock and widgets, themes, fonts,
  backgrounds, terminal config, default apps (browser, terminal, editor), web apps, installing software,
  environment variables, keyboard layouts, language, power profiles, night light, idle, lock screen,
  screenshots, screen recording, reminders, and user-facing maitri commands. Not for maitri source
  development (`maitri dev link`). Making a new theme, shell plugin, app, or game follows
  maitri-make-theme, maitri-make-plugin, maitri-make-app, or maitri-make-game instead, and
  reporting a bug or contributing upstream follows maitri-contribute.
>>>>>>> upstream
---

# maitri Skill

Manage [maitri](https://github.com/maitrios/maitri) Linux systems - a beautiful, opinionated Arch Linux desktop with Hyprland, made by Kindness and grown from Omarchy. <!-- rebrand:keep -->

This skill is for end-user customization on installed systems.
It is not for contributing to maitri source code.

## Topic Guides

Deeper instructions for common areas live next to this file. Read the
matching guide before starting:

<<<<<<< HEAD
- [`hyprland.md`](hyprland.md) - keybindings, monitors (hyprmoncfg), window rules, and other Hyprland config
- [`plugins.md`](plugins.md) - the maitri shell: bar layout, widgets, plugins, idle behavior
- [`theming.md`](theming.md) - themes, backgrounds, and fonts
=======
- [`hyprland.md`](hyprland.md) - keybindings, monitors, window look and feel, keyboard and touchpad, window rules
- [`shell.md`](shell.md) - the maitri shell: bar layout, dock, built-in widgets, idle behavior
- [`theming.md`](theming.md) - switching and tweaking themes, backgrounds, fonts, icons, and the boot screen
- [`apps.md`](apps.md) - default apps, web app and TUI launchers, installing and removing software
- [`system.md`](system.md) - environment variables, toggles, language, power, network, audio, security, updates
>>>>>>> upstream
- [`hooks.md`](hooks.md) - automation hooks that run on system events
- [`capture.md`](capture.md) - screenshots, screen recordings, OCR and QR capture, and file sharing

Making something new has a skill of its own: `maitri-make-theme`, `maitri-make-plugin`, `maitri-make-app`, and `maitri-make-game`. Reporting a bug or contributing a fix upstream follows `maitri-contribute`.

## Critical Safety Rules

For privileged commands, follow the Privilege Escalation rules below: `sudo` when a terminal is available for the password prompt, `pkexec` with a reason for its dialog when it is not. Do not wrap commands that already manage privilege elevation themselves.

**For end-user customization tasks, NEVER modify anything in `/usr/share/maitri/`** - but READING is safe and encouraged.

This directory is owned by the maitri package. Any local changes will be
overwritten on the next `maitri update`.

```
/usr/share/maitri/     # READ-ONLY - NEVER EDIT (reading is OK)
├── bin/                    # Command source (packaged binaries are on PATH)
├── config/                 # Default config templates
├── themes/                 # Stock themes
├── default/                # System defaults
├── shell/                  # maitri shell source and defaults
├── migrations/             # Update migrations
└── install/                # Installation scripts
```

**Reading `/usr/share/maitri/` is SAFE and useful** - do it freely to:
- Understand how maitri commands work: `maitri theme set --help` or `cat $(which maitri-theme-set)`
- See default configs before customizing: `cat "$MAITRI_PATH/config/maitri/shell.json"`
- Check stock theme files to copy for customization
- Reference default hyprland settings: `cat /usr/share/maitri/default/hypr/*`

**Always use these safe locations instead:**
- `~/.config/` - User configuration (safe to edit)
- `~/.config/maitri/themes/<custom-name>/` - Custom themes
- `~/.config/maitri/hooks/` - Custom automation hooks

If the request is to develop maitri itself, this skill is out of scope. Follow repository development instructions instead of this skill.

## Privilege Escalation

For an interactive script or command run in a visible terminal, use `sudo` for
privileged work. maitri may grant passwordless `sudo` access to particular
commands, and the terminal is the appropriate place to request a password
when one is needed.

Use `pkexec` only when the caller cannot interact with a terminal or cannot
enter a password there, such as a command launched by an agent or a graphical
background process. Do not replace `sudo` with `pkexec` merely because a
command changes system state.

The one exception is installing an app maitri curates (a coding agent, an
_Install > CLI_ tool, `gh`, an AI desktop app): use `maitri-pkg-add-curated`,
from a terminal or not. Its polkit action is what lets the machine's own
session install without a password while SSH still asks, which `sudo` can't
tell apart.

When you run `pkexec` yourself, give the password dialog a reason. Without one, the dialog shows who is asking (when it can tell) and the command, shortened once the command gets long. That tells the person what will run, but not why. Set the reason directly before `pkexec`, in the same shell command, using one array for both:

```bash
cmd=(install -d -m 0755 /etc/myapp)
maitri-shell -q maitri.polkit expect "${cmd[*]}" "Claude needs a system configuration directory for MyApp"
pkexec "${cmd[@]}"
```

The reason appears only on a prompt whose command line matches the one you gave it. That is the command after `pkexec`, with each argument joined by single spaces. A bare program name also matches the full path pkexec finds for it. Keep `pkexec`'s own options out of the array (`pkexec --user postgres "${cmd[@]}"`), because they are not part of the command line. The array keeps the two in step. Typing the command twice may not match, because globs, `$` and quoting expand differently inside a string. If they don't match, nothing fails: the dialog just has no reason. The reason replaces the line that names who is asking, and it is shown on a single line, so name yourself and keep it short. Your command still appears on its own line beneath the reason, so don't repeat it. A reason is used once, by the next matching prompt within a minute, and only the latest one is kept. Give each `pkexec` its own reason, and run them one at a time.

## System Architecture

maitri is built on:

| Component | Purpose | Config Location |
|-----------|---------|-----------------|
| **Arch Linux** | Base OS | `/etc/`, `~/.config/` |
| **Hyprland** | Wayland compositor/WM | `~/.config/hypr/` |
<<<<<<< HEAD
| **maitri shell** | Status bar + notifications (Quickshell) | `~/.config/maitri/shell.json` |
| **Launcher/menus** | Vicinae + the maitri extension | `~/.config/maitri/extensions/maitri-menu.jsonc`, `~/.config/vicinae/settings.json` |
| **Alacritty/Foot/Kitty/Ghostty** | Terminals | `~/.config/<terminal>/` |
| **maitri OSD** | On-screen display | Quickshell plugin |
=======
| **maitri shell** | Bar, dock, notifications, panels, OSD (Quickshell) | `~/.config/maitri/shell.json` |
| **Launcher/menus** | Quickshell menu | `~/.config/maitri/extensions/maitri-menu.jsonc` |
| **foot** (default), Alacritty, Kitty, Ghostty | Terminals | `~/.config/<terminal>/` |
| **UWSM** | Session and its environment | `~/.config/uwsm/env.d/` |

The default apps are foot, Google Chrome, Plain (editor), Folio (files), and Omaview (images, video, music); [`apps.md`](apps.md) has the full list and how to change each.
>>>>>>> upstream

## Command Discovery

maitri ships a single `maitri` CLI that dispatches to all `maitri-*` binaries via `maitri <group> <action>`. Always prefer this form — it is self-documenting and stable. The underlying `maitri-*` binaries still exist on `PATH` and remain safe to read for source. The one exception is diagnostics: run `maitri-debug --no-sudo --print` directly. On a package install it lives outside the directory the `maitri` router searches, so `maitri debug` can fail there with "Unknown maitri command".

```bash
# List every documented command and its summary (--all includes hidden commands)
maitri commands

# Show the commands inside a group
maitri theme --help
maitri refresh --help
maitri restart --help

# Show help for a specific command (does not execute it)
maitri theme set --help

# Machine-readable listing (binary, route, summary, args, aliases)
maitri commands --json

# Read a command's source to understand it
cat $(which maitri-theme-set)
```

### Command Groups

Run `maitri --help` for the full list. The most common groups:

| Group | Purpose | Example |
|-------|---------|---------|
| `maitri default` | Default browser, terminal, editor, dictation, agent | `maitri default browser firefox` |
| `maitri refresh` | Reset config to defaults (backs up first) | `maitri refresh shell` |
| `maitri restart` | Restart a service/app | `maitri restart shell` |
| `maitri toggle` | Toggle feature on/off | `maitri toggle idle` |
| `maitri theme` | Theme and background | `maitri theme set <name>` |
| `maitri font` / `icons` | Monospace font, app icon set | `maitri font set <name>` |
| `maitri bar` / `dock` | Bar and dock layout | `maitri bar position bottom` |
| `maitri hyprland` | Windows, monitors, layouts | `maitri hyprland monitor scaling --monitor DP-1 1.5` |
| `maitri display` | Text scaling everywhere | `maitri display text size 14` |
| `maitri device` | Touchpad, touchscreen, keyboard top row | `maitri device touchpad off` |
| `maitri plugin` | Manage/clone shell plugins | `maitri plugin clone maitri.clock` |
| `maitri hook` | Install automation hooks | `maitri hook install theme-set <script>` |
| `maitri install` / `remove` | Curated software installers | `maitri install browser firefox` |
| `maitri pkg` | Package management | `maitri pkg add <pkg>` |
| `maitri webapp` / `tui` | Launchers for web apps and terminal apps | `maitri webapp install` |
| `maitri launch` | Launch apps | `maitri launch browser` |
| `maitri capture` | Screenshots, recordings, OCR, QR | `maitri capture screenshot` |
| `maitri language` / `region` | Display language, date and number formats | `maitri language da` |
| `maitri powerprofiles` | Power profile per power source | `maitri powerprofiles set battery power-saver` |
| `maitri setup` | Interactive setup wizards | `maitri setup security fingerprint` |
| `maitri agent` | Coding agents, accounts, local models | `maitri agent account list` |
| `maitri reminder` | Desktop notification reminders | `maitri reminder 15 "Pickup Jack"` |
| `maitri update` / `snapshot` | System updates and snapshots | `maitri update` |

## Configuration Locations

Hyprland config lives in `~/.config/hypr/` — see [`hyprland.md`](hyprland.md).
The maitri shell (bar, notifications, plugins, idle) is configured in
`~/.config/maitri/shell.json` — see [`shell.md`](shell.md).

### Terminals

```
~/.config/alacritty/alacritty.toml
~/.config/foot/foot.ini
~/.config/kitty/kitty.conf
~/.config/ghostty/config
```

**Command:** `maitri restart terminal`

### Other Configs

| App | Location |
|-----|----------|
| btop | `~/.config/btop/btop.conf` |
| fastfetch | `/etc/fastfetch/config.jsonc` default; `~/.config/fastfetch/config.jsonc` user override |
| lazygit | `~/.config/lazygit/config.yml` |
<<<<<<< HEAD
| git | `~/.config/git/config` |
=======
| starship | `~/.config/starship.toml` |
| git | `~/.config/git/config` (name and email: `maitri setup git`) |
| tmux | `~/.config/tmux/tmux.conf` (`maitri restart tmux`) |
| Shell aliases and exports | `~/.bashrc` |
| Desktop environment variables | `~/.config/uwsm/env.d/` (see [`system.md`](system.md)) |
| Which app opens a file type | `~/.config/mimeapps.list` (see [`apps.md`](apps.md)) |
>>>>>>> upstream

## Safe Customization Patterns

### Edit User Config Directly

For simple changes, edit files in `~/.config/`:

```bash
# 1. Read current config
cat ~/.config/hypr/bindings.lua

# 2. Backup before changes
cp ~/.config/hypr/bindings.lua ~/.config/hypr/bindings.lua.bak.$(date +%s)

# 3. Make changes with Edit tool

# 4. Apply changes
# - Hyprland: auto-reloads on save, but MUST validate with `hyprctl reload` and `hyprctl configerrors`
# - maitri shell: shell.json and user plugin code under ~/.config/maitri/plugins/ hot-reload on save
# - Menus/launcher: ~/.config/maitri/extensions/maitri-menu.jsonc hot-reloads on save
# - Terminals: apply with `maitri restart terminal` (reloads running terminals; foot picks changes up in new windows)
```

### Reset to Defaults -- ALWAYS SEEK USER CONFIRMATION BEFORE RUNNING

When customizations go wrong:

```bash
# Reset specific config (creates backup automatically)
maitri refresh shell
maitri refresh hyprland

# The refresh command:
# 1. Backs up current config with timestamp
# 2. Copies default from $MAITRI_PATH/config/
# 3. Restarts the component where the refresh needs it (e.g. `refresh shell`)
```

## System Commands

```bash
maitri update                  # Full system update
maitri version                 # Show maitri version
maitri-debug --no-sudo --print # Debug info (ALWAYS use these flags)
maitri system lock             # Lock screen
maitri system shutdown         # Shutdown
maitri system reboot           # Reboot
maitri system logout           # Log out
maitri system firmware         # Reboot into the BIOS/UEFI setup
```

**IMPORTANT:** Always run `maitri-debug` with `--no-sudo --print` flags to avoid interactive sudo prompts that will hang the terminal.

## Troubleshooting

```bash
# Get debug information (ALWAYS use these flags to avoid interactive prompts)
maitri-debug --no-sudo --print

# Reset specific config to defaults
maitri refresh <app>

# Refresh specific config file
# config-file path is relative to ~/.config/
# eg. `maitri refresh config hypr/hyprland.lua` will refresh ~/.config/hypr/hyprland.lua
maitri refresh config <config-file>

# Reset every maitri config in $HOME to defaults (destructive)
maitri reinstall configs

# Reinstall all maitri packages and reset every config (nuclear option;
# interactive, needs sudo and a visible terminal, offers a reboot)
maitri reinstall
```

Both reinstalls wipe customizations: confirm with the user before running either.

## Decision Framework

When user requests system changes:

1. **Is it a stock maitri command?** Use it directly
2. **Is it a config edit?** Edit in `~/.config/`, never `/usr/share/maitri/`
3. **Is it a theme customization?** Follow [`theming.md`](theming.md); overlay or fork into `~/.config/maitri/themes/`, never edit a stock theme
4. **Is it automation?** Follow [`hooks.md`](hooks.md); use `maitri hook install` and the hook `.d` directories
5. **Is it a package install?** Prefer a curated `maitri install ...` when one exists, else `maitri pkg add <pkgs...>` (or `maitri pkg aur add <pkgs...>` for AUR-only packages); see [`apps.md`](apps.md)
6. **Is it which app opens something?** Use `maitri default ...` or `xdg-mime`; see [`apps.md`](apps.md)
7. **Is it an environment variable?** `~/.bashrc` for terminals, `~/.config/uwsm/env.d/` for the desktop; see [`system.md`](system.md)
8. **Is it built-in shell/plugin code?** Follow [`shell.md`](shell.md); clone it with `maitri plugin clone`, never edit the packaged copy
9. **Unsure if command exists?** Run `maitri commands` (or `maitri <group> --help` for one group)

### Reminder Requests

When the user asks to set a reminder, use `maitri reminder <minutes> [message]` directly. Convert natural language durations to minutes and title-case short reminder labels when appropriate.

```bash
maitri reminder 15 "Pickup Jack"
maitri reminder 60 "Check laundry"
maitri reminder show
maitri reminder clear
```

## Out of Scope

This skill intentionally does not cover maitri source development. Do not use this skill for:
- Editing files in `/usr/share/maitri/` (`bin/`, `config/`, `default/`, `shell/`, `themes/`, `migrations/`, etc.)
- Creating or editing migrations
- Running `maitri dev ...` commands

## Example Requests

- "Change my theme to ember" -> `maitri theme set ember`
- "Add a keybinding for Super+E to open file manager" -> Check existing bindings first, then use `o.rebind` to replace one or `o.bind` to add one in `~/.config/hypr/bindings.lua`
<<<<<<< HEAD
- "Configure my external monitor" -> Arrange it in `hyprmoncfg` and save a profile (see `hyprland.md`)
- "Make the window gaps smaller" -> Edit `~/.config/hypr/looknfeel.lua`
- "Turn on night light" -> `maitri toggle nightlight` (for time-based schedules, edit `~/.config/hypr/hyprsunset.conf` profiles, then `maitri restart hyprsunset`)
=======
- "Configure my external monitor" -> `maitri hyprland monitor scaling|resolution|rotate --monitor <name> ...`; edit `~/.config/hypr/monitors.lua` only for the extras in hyprland.md (disabled outputs, 10-bit, VRR, unlisted modes)
- "Make the window gaps smaller" -> Edit `~/.config/hypr/looknfeel.lua` (`maitri hyprland window gaps toggle` turns them off entirely)
- "Make windows square" -> `maitri hyprland corners sharp`
- "Turn on night light" -> `maitri toggle nightlight` (for a schedule, see `system.md`: hyprsunset must also be started from `autostart.lua`)
- "Make Firefox my default browser" -> `maitri default browser firefox` (installs it first if it's missing)
- "Use Ghostty instead of foot" -> `maitri install terminal ghostty` (installs it and makes it the default)
- "Open PDFs in another app" -> `xdg-mime default <app>.desktop application/pdf`
- "Add YouTube as an app" -> `maitri webapp install "YouTube" https://youtube.com <icon-url>`
- "Show a 12-hour clock" -> `maitri bar set maitri.clock format "h:mm AP"`
- "Move the bar to the bottom" -> `maitri bar position bottom`
- "Keep my laptop awake" -> `maitri toggle idle stay-awake`
- "Add a Danish keyboard layout" -> `kb_layout = "us,dk"` in `~/.config/hypr/input.lua` (or `maitri setup keyboard`)
- "Set an environment variable for all apps" -> A file in `~/.config/uwsm/env.d/`, applied at next login
- "Make text bigger everywhere" -> `maitri display text size <9-20>`
>>>>>>> upstream
- "Set a reminder to pickup jack in 15 minutes" -> `maitri reminder 15 "Pickup Jack"`
- "Show my reminders" -> `maitri reminder show`
- "Clear all reminders" -> `maitri reminder clear`
- "Customize the ember theme colors" -> Overlay: put an edited `colors.toml` in `~/.config/maitri/themes/ember/`, then re-apply the theme (see `theming.md`)
- "Run a script every time I change themes" -> Install it with `maitri hook install theme-set <script>`
- "Change how workspace labels are rendered" -> Clone `maitri.workspaces`, which switches the bar to `<username>.workspaces`, then edit the clone
- "Lock after ten minutes" -> Set `idle.lock` to `600` in `~/.config/maitri/shell.json`
- "Reset shell/bar to defaults" -> `maitri refresh shell`
- "Record my screen" -> `maitri screenrecord --fullscreen`, then `maitri screenrecord --stop-recording` (see `capture.md`)
- "Report this bug to maitri" -> Follow the maitri-contribute skill
