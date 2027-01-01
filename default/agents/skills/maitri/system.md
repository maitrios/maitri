# System: Environment, Toggles, Hardware, and Updates

Read this before setting environment variables or changing idle, power, language, network, audio, security, or update behavior.

## Environment Variables and Shell Setup

- Shell aliases, functions, and exports for terminals go in `~/.bashrc`. Updates never overwrite it.
- Variables the whole desktop should see go in a file in `~/.config/uwsm/env.d/` (e.g. `~/.config/uwsm/env.d/20-mine`, with `export NAME=value` lines). They take effect at the next login. These files run before the desktop starts, so a shell error in one sends the user back to the login screen: keep the syntax plain, and tell the user that moving the file out of `env.d` undoes it.
- maitri's own session defaults (`TERMINAL=xdg-terminal-exec`, `EDITOR="maitri-launch-editor --inline"`, and so on) are in `$MAITRI_PATH/default/uwsm/default`; override them in `env.d` rather than editing `~/.config/uwsm/default`.

## Toggles

```bash
maitri toggle idle [stay-awake|allow-idle|status]   # Keep the machine awake (Super+Ctrl+I)
maitri toggle notification silencing                # Do not disturb
maitri toggle nightlight                            # Warm the screen now
maitri toggle screensaver                           # Screensaver on idle
maitri toggle suspend                               # Suspend in the system menu
maitri toggle crash-capture                         # "Process crashed" notifications
maitri crash mute <program> [on|off]                # ...for one program only
```

A scheduled night light needs hyprsunset running from login: set the profiles in `~/.config/hypr/hyprsunset.conf`, add `o.launch_on_start("hyprsunset")` to `~/.config/hypr/autostart.lua`, then `maitri restart hyprsunset` to start it now.

## Language, Region, and Time

```bash
maitri language [<code>|list]     # Display language of maitri and its apps
maitri region formats [<code>|list|default]  # How dates, times, numbers, and units are written
maitri menu timezone              # Pick the timezone
maitri weather location --set <place>
```

## Power and Sleep

```bash
maitri powerprofiles list
maitri powerprofiles set [autodetect|ac|battery] [power-saver|balanced|performance]  # Remembered per power source
maitri hibernation setup          # Or: maitri hibernation remove
```

Idle and lock timing is in [`shell.md`](shell.md).

## Network, Bluetooth, and Audio

Network and Bluetooth panels are on Super+Ctrl+N and Super+Ctrl+B, and `nmtui` works for anything they don't cover.

```bash
maitri dns [Cloudflare|Google|DHCP|Custom]
maitri network band [auto|2.4|5|6]          # Pin the Wi-Fi band
maitri network password <interface>         # Print the Wi-Fi password
maitri network speedtest [down|up]
maitri bluetooth power <on|off|toggle>
maitri audio output switch                  # Next output, keeping mute
maitri audio input mute
maitri restart audio|bluetooth|wifi|trackpad   # When one gets stuck
```

## Security

```bash
maitri setup security fingerprint     # Fingerprint for sudo, polkit and the lock screen
maitri setup security fido2           # Security key for sudo and polkit
maitri setup security sshd            # SSH server, firewall, and an authorized key
maitri setup security ssh-agent
maitri remove security <fingerprint|fido2|sshd|sudoless-docker>
maitri sudo passwordless [MINUTES|permanent|--disable]
maitri drive password                 # Change the disk encryption password
```

These are interactive: run them in a terminal the user can see.

## Updates, Snapshots, and Recovery

Always update with `maitri update`, never `pacman -Syu` or `yay -Syu`: maitri's update takes a snapshot first and runs its migrations and config updates with the new packages, and maitri blocks a direct system upgrade.

```bash
maitri update                        # Snapshot, packages, migrations, config updates
maitri snapshot create               # Or: maitri snapshot restore
maitri channel set <stable|rc|edge>  # Which maitri release stream to follow
maitri kernel [list|set <kernel>]    # Kernel Limine boots by default
maitri update firmware
maitri setup factory reset           # Back to a fresh install (destructive; confirm with the user first)
```

## AI Agents and Dictation

- `maitri default agent <name>` picks the coding agent that `maitri agent` and the bar's agents panel use. Personal rules for every agent go in `~/.agents/AGENTS.md` (`maitri agent instructions --edit`).
- `maitri agent account list|add|use` manages Claude, Codex and Grok subscription accounts; `maitri models use best <text|image|video|music>` runs the recommended open model of that kind on this machine.
- `maitri agent resume set [--agent <name>] [--session <id>|--continue] [--dir <path>] [--prompt <text>|--prompt-file <path>]` arms a one-shot resume that reopens the coding agent on the next login and disarms itself automatically (`status` inspects it, `off` cancels it). Pass `--session <id>` when you know your current session/conversation ID, `--continue` to rejoin the latest session in `--dir` (supported for `agy`, `claude`, `codex`, `pi`, `opencode`, and `kilo`), or omit both to open a fresh session with a concrete handoff prompt; if the agent needs another reboot, arm it again. On encrypted disks, unattended reboots also need Passwordless Login (`maitri-setup-security-passwordless-login --active` checks it; never enable it without the user's go-ahead).
- Dictation is Alt+Space, or hold Right Alt to talk; `maitri default dictation <superwhisper|voxtype|hex>` picks the backend. Superwhisper installs a `superwhisper` skill of its own for its settings.
