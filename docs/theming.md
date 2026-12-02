# maitri theming

maitri themes live under `themes/<name>/` in the source tree (installed at
`/usr/share/maitri/themes/<name>/`), with optional user themes under
`~/.config/maitri/themes/<name>/`. A theme normally starts with a
`colors.toml`; maitri generates the active theme files from
`default/themed/*.tpl` when `maitri-theme-set <name>` runs.

<<<<<<< HEAD
Beyond `colors.toml` and hand-written config overrides, every first-party theme
ships:

- `backgrounds/` (users overlay their own via
  `~/.config/maitri/backgrounds/<name>/`; the active image is the
  `~/.local/state/maitri/current/background` symlink)
- `icons.theme`
- `unlock.png`, the Plymouth boot logo `maitri-plymouth-set-by-theme` installs
- `preview-unlock.png`, the thumbnail `maitri-plymouth-switcher` shows; a theme
  without one is left out of `maitri-plymouth-list`

Daybreak also ships a legacy `light.mode` marker, though its `colors.toml`
already sets `mode = "light"`, which takes precedence.

A theme may ship a `preview.png` for the theme switcher, but none of the
first-party themes do: `maitri-theme-switcher` falls back to the first image in
`backgrounds/`.
=======
Beyond `colors.toml` and hand-written config overrides, a first-party theme can ship `backgrounds/` (users overlay their own via `~/.config/maitri/backgrounds/<name>/`; the active image is the `~/.local/state/maitri/current/background` symlink), `preview.png` for the theme switcher, `keyboard.rgb`, and a `light.mode` marker file.
>>>>>>> upstream

The boot splash, with its drive-unlock prompt, the login screen, and the shutdown icon take the theme's `background`, `foreground`, `accent` and `red` (or optional `splash_background`, `splash_foreground`, `splash_accent` and `splash_error` overrides in `colors.toml`), not images it ships ([boot-splash.md](boot-splash.md#colors)). Apple Silicon keeps Plymouth, in maitri's default look, for its drive unlock.

The built-in themes' stills live in [omacom/omarchy-themes-backgrounds](https://github.com/omacom/omarchy-themes-backgrounds), not in this repository, and ship as the `maitri-themes-backgrounds` package into `/usr/share/maitri/themes/<name>/backgrounds/`. `maitri-theme-set` copies that packaged `backgrounds/` (stills, intros and loops) into the theme it stages without overwriting what the theme ships, so a dev-linked checkout gets them too. A theme left with no backgrounds at all, its own or the user's, gets one drawn from its colors: `maitri-theme-bg-generate` writes `backgrounds/maitri.png`, the maitri mark in the theme's `accent` centered on its `background`.

A theme can pair a still background with a silent intro video using matching filenames: `backgrounds/0-winding-road.webp` and `backgrounds/intros/0-winding-road.mp4`. The video plays automatically at login, when switching to that theme with this background selected, and when this background is chosen within the current theme (`maitri-theme-bg-set`, `maitri-theme-bg-next`, the background picker, or reselecting the theme). No registration, checksum file or manual setting is needed. Supported video extensions are `mp4`, `m4v`, `mov`, `webm`, `mkv` and `avi`. Intro videos stay inside the nested `intros/` directory so the background picker does not list them as looping wallpapers. An image selected from another directory looks for its intro in that directory's own `intros/`, so a same-named custom image cannot inherit a theme's video. The built-in themes' intros live in [omacom/omarchy-themes-intros](https://github.com/omacom/omarchy-themes-intros), not in this repository, and ship as the `maitri-themes-intros` package into these same `backgrounds/intros/` directories.

Aim for a video between five and seven seconds long that opens on its scene setup and ends on the matching still. The shell provides the opening crossfade, so an added fade from black is unnecessary. OWE owns decoding, mute and the handoff back to that image. The theme picker prepares the highlighted theme's remembered intro offscreen, paused at its opening frame. OWE keeps one prepared clip and an idle renderer for up to one minute, then releases them. A theme switch also starts preparation while its templates render; OWE compares the selected video with the prepared clip before resuming it. Older OWE versions use the ordinary startup path. Hyprland and the login screen's Hyprland use a black compositor background. On a fresh login, the startup cover (`shell/startup-cover.qml`, an instance of its own that `maitri-launch-shell` starts ahead of a session's first shell) draws the boot splash's look, the theme's background with the logo and a progress bar, above the bar and wallpaper until the bar has loaded and OWE has a moving video frame; the shell then tells it to reveal, and it fills its bar and fades out over 420 ms, showing both together. With intros disabled or unavailable, it waits for the still to be ready instead. A ten-second deadline releases the cover if a missing wallpaper or failed plugin never becomes ready. Ordinary shell restarts preload the selected still alongside the bar without mapping that login cover. Login intros use the Hyprland instance signature, so logging out and back in plays the intro again. The launcher consumes the current session before waiting up to five seconds for OWE. Shell restarts and a daemon starting after that window cannot play a delayed intro. The shell's `BackgroundSwitch` service sequences every change that involves an intro: `maitri-theme-set` puts up its cover and hands the rest over with `maitri-shell shell playThemeIntro`, and `maitri-theme-bg-set` hands a whole background change over with `maitri-shell shell switchBackground`. Each step waits on the event that allows it: the background link moves once the cover is on screen, the new still goes in under the cover before OWE starts the clip in its first-frame mode, and the cover fades once the clip is moving. An interrupted video supplies its currently playing frame as the outgoing snapshot. Rapid selections wait for the previous opening fade to finish before capturing it. Theme replacement and playback wait for the outgoing cover to decode and reach the compositor on every screen. A persistent layer holds that outgoing wallpaper until OWE hides the shell background and reports a ready video with an advancing playback position and no outgoing still transition, then crossfades it over 420 ms while applying the new bar palette. The shell retains its background service and decoded wallpaper while it is hidden, so handing the still back does not recreate them. App retints wait until the opening crossfade completes, with a three-second bound, so they do not compete with its first frames. The compositor reload waits until playback finishes because reloading Hyprland pauses video presentation. A switch superseded during its intro carries its reload over until no intro plays. Failed playback releases the pending palette, and a newer theme invalidates the older handoff. A background change uses the same cover and crossfade with the unchanged palette and no compositor reload; reselecting the background already shown plays nothing. A change to a still without an intro of its own, made while an intro plays, holds the playing frame under the cover and opens it with the ordinary slanted cut once OWE hands the desktop back. Refreshing a theme and headless setup do not trigger intros. Appearance > Animations suppresses playback along with the other animations. The `maitri theme bg intro toggle` command can toggle intros separately.

A still can also have a loop under the same name in `backgrounds/loops/`, such as `backgrounds/loops/0-winding-road.mp4`. OWE plays it in the still's place, after the still's intro if it has one, and goes back to the still when animations are turned off or the machine runs on battery, since decoding a loop costs a laptop several watts. It resumes on AC power. The background link keeps naming the still, so the background picker, cycling, theme memory and the lock screen only ever see stills. A loop's first frame is its still and its last frame leads straight back into it, so it repeats without a jump. Keep the motion small and steady through the whole clip, since easing in or out at the ends reads as the picture starting and stopping. Keep a loop to twenty seconds or less, so its file stays small. Encode it as H.264 at no more than the still's size, with one keyframe per loop, no B-frames, and colour tags matching the matrix it was encoded with, so its first frame matches the still on screen. The built-in themes' loops live in [omacom/omarchy-themes-loops](https://github.com/omacom/omarchy-themes-loops), not in this repository, and ship as the `maitri-themes-loops` package into these same `backgrounds/loops/` directories.

A built-in theme can be limited to the machines it was made for with a `hardware` file listing their top-level device-tree compatible strings, one per line (`maitri-hw-match-device-tree`); `themes/anduril-bluechip/hardware` holds `anduril,bluechip`. `maitri-theme-available <name>` answers for one theme; `maitri-theme-list` and the theme picker (`maitri-theme-switcher`) leave out a theme made for other hardware, and a theme without the file is offered everywhere. On a machine it does match, that theme is also the one a new user starts on, ahead of the region's (`maitri-theme-default`, read by `install/user/theme.sh`). The file hides a theme and does not lock it: `maitri theme set <name>` still applies it anywhere, and a copy in `~/.config/maitri/themes/` is always listed.

A theme installed from a git repo is held to a much shorter list; see [What an installed theme may not ship](#what-an-installed-theme-may-not-ship).

## Theme activation flow

`maitri-theme-set <name>` builds a clean staging directory at
`~/.local/state/maitri/current/next-theme`:

1. Copy the first-party theme from `themes/<name>/`.
2. Overlay `~/.config/maitri/themes/<name>/`, in full when the user wrote it and filtered when it came from a git repo, naming anything it dropped on stderr.
3. If needed, generate `colors.toml` from `alacritty.toml`.
4. Run `maitri-theme-set-templates` to render templates into the staging
   theme.
5. Move the staging theme into `~/.local/state/maitri/current/theme`, write
   `~/.local/state/maitri/current/theme.name`, and notify the running shell.

Template rendering only happens when the staged theme has `colors.toml`.
Existing files are never overwritten by a template, so a hand-written
`themes/<name>/shell.toml` or `hyprland.lua` wins over
`default/themed/shell.toml.tpl` or `hyprland.lua.tpl`.

User templates in `~/.config/maitri/themed/*.tpl` are processed before the
built-in templates. If a user template has the same output filename as a
built-in template, the built-in output is skipped.

After activation, `maitri-theme-set` retints what is on screen first: the terminals and the programs inside them (`visible_theme_commands`), plus the Hyprland reload when no background intro is playing (an intro reloads after playback). Those run in parallel and the command waits for them. The rest of the apps — GTK, the browser, editors, agents, the keyboard backlight (`other_theme_commands`) — then retint in parallel, followed by the `theme-set` hook (`~/.config/maitri/hooks/theme-set*`, theme name in `$1`). During an intro they wait for its reveal first.

A switch from the theme picker, the menu or a script does not wait for that second group: the command returns and the group finishes in the background, writing its output to `~/.local/state/maitri/theme-set.log` and naming any retint that failed in a notification. Run in a terminal, or with `MAITRI_THEME_WAIT=1`, it waits for everything and reports failures on stderr, so a retint that needs a sudo password can ask for it there. A systemd service or timer that sets the theme should set `MAITRI_THEME_WAIT=1` as well: when a oneshot unit finishes, systemd stops whatever is left in its cgroup, and the background group with it. A failed retint never changes the exit status. Batches from quick successive switches run one at a time, and a batch whose theme was replaced before it got its turn skips the retints (its hook still runs), so an older theme's slow write can't land after a newer one. Making a new app follow theme changes means adding its restart/retint command to one of the two lists in `bin/maitri-theme-set`. Runs serialize on a `flock`, so scripted theme changes queue instead of racing.

Last, it starts `maitri-theme-set-herdr-machines` detached. That command sets the same theme on every enabled `herdr machine list` target that runs maitri, over SSH inside the remote's live Hyprland session, and logs each machine's result to `~/.local/state/maitri/theme-set-herdr-machines.log`. Sync is off by default. The `herdr-theme-sync` toggle turns it on, and a machine only sends and accepts themes while it is on. A mirrored change carries `MAITRI_THEME_SYNC_FROM`, so the receiving machine never sends it on.

## Herdr desktop app

`herdr-app.json.tpl` generates the Herdr desktop app's terminal palette and primary-button colors, and `maitri-theme-set-herdr-app` publishes it atomically as `themes/maitri.json` in Herdr's home (`$HERDR_APP_HOME`, otherwise `$XDG_CONFIG_HOME/herdr-app`, otherwise `~/.config/herdr-app`) when that home exists. Herdr 0.1.11 and newer reload that file live. This is separate from the terminal Herdr client's remote-machine theme mirroring above.

A theme switch only replaces that file: it never contacts Herdr, touches its `settings.json` or reselects a theme, so a theme picked inside Herdr stays picked. Selecting maitri is `maitri-theme-set-herdr-app --activate`, which runs `herdr-app do app.theme --name maitri` against the running window. `maitri-install-ai-herdr` does that once the freshly installed app opens. Herdr keeps one theme choice for light and one for dark and `app.theme` sets the half that matches the palette, so the other appearance keeps its own choice until maitri is picked there too.

The helper holds the theme-switch staging lock while it reads and publishes, so a queued run can't publish an older palette. A palette with unresolved or invalid colors keeps the last good theme and skips without failing the switch.

## What an installed theme may not ship

`themes/<name>/` in this repo is maitri's own code and is trusted. So is a theme the user wrote by hand in `~/.config/maitri/themes/<name>/`: it is their machine and their file, and both stage in full.

`maitri theme install <url>` is different. It clones a stranger's git repo straight into that same directory, so the contents are whatever the theme author pushed. `maitri-theme-set` tells the two apart the way `maitri-theme-extras` already does — a `.git` directory means it was cloned, while a plain directory or a symlink to a working copy is the user's own — and from a cloned one it drops only what can run code, write raw escape sequences to the terminal, or fake what the browser shows:

- any `*.lua` — Hyprland `require`s a theme's `hyprland.lua` and `gum_env.lua` at login, and Neovim loads its `neovim.lua` at startup
- `alacritty.toml`, `foot.ini`, `ghostty.conf`, `kitty.conf` — each names the program the terminal launches
- `vscode.json` — names the extension `maitri-theme-set-vscode` installs, and a VS Code extension is arbitrary JavaScript
- `emacs-theme.el` — Elisp, which Emacs runs when it loads the theme
- `herdr.toml` — `maitri-theme-set-herdr` splices it into herdr's own `config.toml`, which runs commands
- `glamour.json` — gh and glow write its prefix strings to the terminal as they are, so an escape sequence in one could rewrite the clipboard
- `firefox-userChrome.css`, `firefox-userContent.css` — browser chrome CSS can draw over the URL bar, which is enough to fake the address a page shows

<<<<<<< HEAD
A theme's `gtk.css` is kept, but `maitri-theme-set-gtk` only splices it into the user's GTK config when every line is an `@define-color name #RRGGBB;`, a comment or blank; otherwise GTK apps drop back to their own look. With the `skip-gtk-theme-changes` toggle on, `maitri-theme-set-gtk` leaves GTK alone and the colours of the last theme it applied stay in place. It rewrites gtk.css by moving a new copy into place, which keeps the file's mode but not ACLs or extended attributes; a symlinked or hard-linked gtk.css is left alone with a hint instead.
=======
Symlinks are dropped with them, at any depth; in a cloned theme they point wherever the theme author chose. Everything a cloned theme ships that is colour is kept, including files maitri would otherwise have generated — `btop.theme`, `chromium.theme`, `helix.toml`, `shell.toml`, `keyboard.rgb` and the rest — so a theme can still say exactly how it wants each app to look. What is dropped gets generated from `default/themed/*.tpl` instead, and is named on stderr.
>>>>>>> upstream

Symlinks are dropped with them, at any depth; in a cloned theme they point wherever the theme author chose. Everything a cloned theme ships that is colour is kept, including files maitri would otherwise have generated — `btop.theme`, `helix.toml`, `shell.toml`, `zed.json`, `jetbrains.icls`, `icons.theme`, `keyboard.rgb` and the rest — so a theme can still say exactly how it wants each app to look. What is dropped gets generated from `default/themed/*.tpl` instead, and is named on stderr.

A denylist is only right while it is maintained. Adding a template for another terminal, or for another editor whose theme file runs code (Neovim's Lua, Emacs' Elisp; Zed and JetBrains only read colours), means adding it to `INSTALLED_THEME_DENIED` in `bin/maitri-theme-set`; `test/shell.d/theme-staging-test.sh` fails on any `default/themed/*.tpl` whose output is recorded as neither code nor colour, so a new template cannot be added without that decision being made.

A theme predating `colors.toml` is not left without a palette: its `alacritty.toml` is read through `maitri-theme-colors-from-alacritty` into a scratch directory and only the resulting `colors.toml` is staged, so the colors survive and the terminal config does not.

The restriction lives in `maitri-theme-set` rather than in `maitri-theme-install` on purpose. Filtering at staging also covers themes installed before the rule existed and files a theme gains later through `maitri theme update`.

What this does not cover: a theme distributed as an archive rather than a git repo, extracted into `~/.config/maitri/themes/` by hand, is indistinguishable from one the user wrote and stages in full. `maitri theme install` only takes git URLs, so the supported path is always filtered, but the check is a statement about where a theme came from and not a sandbox.

## `colors.toml`

`colors.toml` provides the palette keys used by templates. Keys are grouped
semantic-first: accent/selection/muted, then the backgrounds, then the
foregrounds, then the named colors:

```toml
mode = "dark"

accent = "#7aa2f7"
selection = "#292e42"
muted = "#414868"
border = "#5b6382"
border_focus = "#4f6aa8"
hint = "#7aa2f7"
link = "#bb9af7"

background = "#1a1b26"
dark_background = "#13141c"
darker_background = "#0e0e14"
lighter_background = "#24283b"

foreground = "#a9b1d6"
dark_foreground = "#565f89"
light_foreground = "#b4bee6"
bright_foreground = "#c0caf5"

red = "#f7768e"
blue = "#7aa2f7"
```

Any key can be referenced from a template with `{{ key }}`. The foundational
shell palette is loaded from:

- `foreground` — primary readable text color
- `background` — primary background color
- `accent` — the theme's highlight color. Falls back to `blue` (`color4`).
- `muted` — structural de-emphasis: dividers, borders, separators, indent
  guides, scrollbar tracks; also serves as ANSI `color8`. It is a *line* color,
  not a text color — in the shipped palettes it sits at 1.5–3.9:1 against
  `background`, so text set in it is unreadable.
- `dark_foreground` — de-emphasized *text*: comments, placeholders, line
  numbers, secondary labels. This is the key templates should use whenever the
  value ends up as glyphs a person reads. Falls back to `color8`, then
  `foreground`, so it always resolves.
- `comment` — the same value as `dark_foreground`, under the name editors use.
  Falls back to `dark_foreground` moved toward `foreground` until it clears
  4.5:1, so a theme with only `color0` to `color15` doesn't get a `color8`
  comment at 2:1. When `foreground` itself is under 4.5:1, the fallback stops
  at `foreground`, so comments are never louder than body text.
- `selection` — the selection fill: a tint of `accent`, light enough that
  `foreground` stays readable on it. Text on `selection` is `foreground` (or
  `bright_foreground`). `accent` isn't a text color there: on daybreak it's
  3.8:1. A theme with neither `selection` nor `selection_background` gets
  `background` mixed 26% toward `accent` (or `blue`), and further until it
  sits 1.5:1 off the background, so a selection is never plain grey.
- `border` — neutral lines that need to be seen: input outlines, panel and
  table edges. Unlike `muted` it clears 3:1 against `background`. Falls back to
  `muted` moved toward `foreground` until it clears 3:1.
- `border_focus` — the focused or floating border, a step of `accent` toward
  `background` that clears 3:1. Falls back to `background` mixed 60% toward
  `accent`, then moved back toward `accent` until it clears 3:1, the same
  step the Neovim palette takes. If that lands within 1.3:1 of the accent
  (an accent that only just clears 3:1 itself), it steps the other way, from
  the accent toward black on a light background or white on a dark one,
  until it sits 1.3:1 off the accent.
- `hint` — hint diagnostics. It's `accent` unless the accent sits near `red`,
  `orange`, `cyan` or `green` (error, warning, info, ok), when it's the next
  hue that doesn't. Falls back to `accent`, so a theme whose accent is orange,
  red or cyan should set `hint` itself.
- `link` — links, drawn underlined. It stays at least 60° of hue from
  `accent` so a link never reads as a heading. Falls back to the first of
  `blue`, `magenta`, `magenta` mixed half toward `red`, and `orange` that is
  60° clear of the accent, the order the Neovim palette tries, moved toward
  `foreground` until it clears 4.5:1.
- `urgent` / `red` / `color1`

Themes and user templates using the legacy short names remain supported.
Canonical names take precedence when both forms are defined, and resolved
canonical values are also exposed through their legacy names:

| Canonical | Legacy |
|-----------|--------|
| `background` | `bg` |
| `dark_background` | `dark_bg` |
| `darker_background` | `darker_bg` |
| `lighter_background` | `lighter_bg` |
| `foreground` | `fg` |
| `dark_foreground` | `dark_fg` |
| `light_foreground` | `light_fg` |
| `bright_foreground` | `bright_fg` |

The neutral ramp is centered on `background -> bright_foreground`. Dark themes
should read from darkest to lightest; light themes should read from lightest to
darkest. Terminal and editor cursors use `bright_foreground`; there is no
separate cursor palette key. `selection` is the text-selection background stop
in that ramp; maitri derives `selection_background = selection` and
`selection_foreground = bright_foreground`. Use
`maitri dev theme-preview [theme]` to inspect that ramp, including
`dark_background`, `darker_background`, and a selected-text sample.

### The hue model

The first-party themes share one set of syntax hues, and each theme's accent
takes the slot nearest to it. `test/shell.d/theme-hue-test.sh` holds every
shipped theme to these rules (hue angles are HSL, the same measure the Neovim
palette uses to keep links off the accent):

- `red`, `orange`, `yellow`, `green`, `cyan`, `blue` and `magenta` sit at
  355°, 25°, 56°, 125°, 172°, 220° and 270°, so no two are closer than 30°.
  They're built at one OKLCH chroma (0.14) in a narrow lightness band, so no
  hue shouts over the others. The slot the accent takes keeps the accent's
  own chroma. Where sRGB can't reach that chroma (blue on
  dark, cyan and yellow on light) it gets as close as it can, so the test
  allows a spread of 0.03 on dark themes and 0.06 on daybreak.
- The syntax hue nearest the accent *is* the accent: amethyst's and daybreak's
  `magenta`, spark's `blue`, harbor's `cyan`, ember's `orange`, garnet's `red`.
  Every other syntax hue is at least 30° from it, so the accent never sits a
  few degrees off a code color. It shows up in each theme's code on purpose.
- `link` is at least 60° from the accent and `hint` at least 40° from `red`,
  `orange`, `cyan` and `green`. (Neovim's own guard on a `hint` is a distance
  in RGB rather than hue, which every shipped theme clears by a wide margin.)
- Every syntax color, `link`, `hint` and `dark_foreground` clears 4.5:1, and
  `border` and `border_focus` clear 3:1. Daybreak, the light theme, uses the
  same angles at its own lightness and is measured against
  `dark_background`, the float surface, so text holds up there too.
- The `bright_*` colors are the same hues, a step lighter on dark themes. On
  daybreak they also clear 4.5:1, since terminals draw bold text in them.

A user theme doesn't have to follow any of this. The fallbacks above fill in
the new roles from the ones it already has.

## Template placeholders

Templates are plain files ending in `.tpl`. `maitri-theme-set-templates`
replaces placeholders with values from `colors.toml`.

### Color placeholders

For a color key such as `accent = "#7aa2f7"`:

| Placeholder | Output |
|-------------|--------|
| `{{ accent }}` | `#7aa2f7` |
| `{{ accent_strip }}` | `7aa2f7` |
| `{{ accent_rgb }}` | `122,162,247` |

### Color mixing

`mix`, `mix_strip`, and `mix_rgb` blend two hex colors by a fraction or
percentage:

```text
{{ mix background foreground 15% }}
{{ mix_strip background accent 0.35 }}
{{ mix_rgb color0 color7 50 }}
```

### Readable text

`readable` moves a color toward `foreground` until it clears 4.5:1 on a
surface, given as a key or as the same arguments `mix` takes:

```text
{{ readable green background }}
{{ readable green dark_background accent 30% }}
```

Use it for text drawn on a fill the theme doesn't define, such as git colors
on a selected row. On a fill where the color already clears 4.5:1 it comes
back unchanged.

`outline` takes the same arguments and stops at 3:1, for borders and other
lines, such as `{{ outline border lighter_background background 50% }}` for an
outline on a raised surface.

### Gradient helpers

Some theme keys can be either a solid color or a Hyprland-style gradient:

```toml
hyprland_active_border = "rgba(33ccffee) rgba(00ff99ee) 45deg"
```

Gradient helper placeholders understand those values:

| Helper | Use | Example output |
|--------|-----|----------------|
| `{{ hypr_gradient hyprland_active_border accent }}` | Hyprland Lua config | `{ colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 }` |
| `{{ shell_gradient hyprland_active_border accent }}` | shell border tokens | `rgba(33ccffee) rgba(00ff99ee) 45deg` |
| `{{ gradient_start hyprland_active_border accent }}` | flat-color-only consumers | `#33ccff` |

The second argument is a fallback. For example,
`{{ shell_gradient hyprland_active_border accent }}` means: use
`hyprland_active_border` if the theme defines it; otherwise use `accent`.
The helper does not choose the first color unless you use `gradient_start`.

## `shell.toml`

`shell.toml` contains shell surface roles, control states, spacing, typography,
and bar sizing. The default generated file comes from
`default/themed/shell.toml.tpl`.

Themes can override the entire generated file by shipping `shell.toml`, or just
one section by shipping `shell.<section>.toml`. For example,
`shell.lock.toml` replaces only the `[lock]` section after the default
`shell.toml` has been generated:

```toml
text        = "#ffffff"
placeholder = "#ffffff"
border      = "#ffffff"
```

The filename decides the target section, so the `[lock]` header is optional.

The running shell reads `shell.toml` into two QML singletons:

- `Color` for palette and surface roles like `Commons.Color.menu.border`.
- `Style` for controls, spacing, font scale, corner radius, and bar sizing.

### Borders

Shell border tokens accept either a solid color or a gradient in the same key:

```toml
[notifications]
border = "#7aa2f7"
```

or:

```toml
[notifications]
border = "rgba(33ccffee) rgba(00ff99ee) 45deg"
```

Do not add a separate `border-gradient` key for new themes. The parser still
accepts `border-gradient` and `*-border-gradient` for compatibility with older
configs, but the canonical form is the border key itself.

Border alphas apply to solid borders and to every gradient stop:

```toml
[notifications]
border       = "rgba(33ccffee) rgba(00ff99ee) 45deg"
border-alpha = 0.8
```

If a color stop already includes alpha, the stop alpha and `border-alpha` are
combined.

### Border widths

Border widths accept CSS-style lists:

```toml
border-width = 2          # all sides
border-width = "2 4"      # top/bottom, right/left
border-width = "2 4 6"    # top, right/left, bottom
border-width = "2 4 6 8"  # top, right, bottom, left
```

Per-side keys override the list:

```toml
[notifications]
border-width = 2
border-width-left = 6
```

That gives notifications a 2px border on the top, right, and bottom, and a 6px
left edge.

State-specific borders follow the same pattern. A selected menu row can use a
different width from the card border:

```toml
[menu]
selected-border = "accent"
selected-border-width = "1 1 1 4"
```

For state-specific surfaces such as lock and polkit, the token name prefixes
the width key:

```toml
[lock]
border-active = "rgba(33ccffee) rgba(00ff99ee) 45deg"
border-active-width-left = 6
```

### Control borders

`[controls]` governs shared controls such as buttons, dropdowns, text fields,
toggles, and cursor rows. Each state has a fill color, optional border value,
border width, and border alpha:

```toml
[controls]
normal-color        = "#a9b1d6"
normal-border       = "#a9b1d6"
normal-border-width = 1
normal-border-alpha = 0.4

hover-cursor-color        = "#a9b1d6"
hover-cursor-border       = "#a9b1d6"
hover-cursor-border-width = 1
hover-cursor-border-alpha = 0.25
```

The `*-border` keys can also be gradients:

```toml
[controls]
focus-border = "rgba(33ccffee) rgba(00ff99ee) 45deg"
focus-border-width = "2 2 2 4"
```

Set a border width to `0` to keep the fill but remove that state border.

### Surface sections

Common shell sections include:

- `[bar]`
- `[controls]`
- `[popups]`
- `[tooltip]`
- `[notifications]`
- `[launcher]`
- `[menu]`
- `[polkit]`
- `[lock]`
- `[image-picker]`
- `[spacing]`
- `[font]`

Clipboard and emojis inherit menu tokens. Popups are used by bar flyouts,
dropdowns, OSD, and popup cards.

## QML border API

Plugin and shell QML should use `BorderSurface` for theme-aware borders:

```qml
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BorderSurface {
  color: Commons.Color.popups.background
  borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 2)
  padding: Style.spacing.popupPadding

  Item {
    anchors.fill: parent
    anchors.topMargin: parent.contentTopInset
    anchors.rightMargin: parent.contentRightInset
    anchors.bottomMargin: parent.contentBottomInset
    anchors.leftMargin: parent.contentLeftInset
  }
}
```

Use `Border.surfaceSpec(section, token, fallbackColor, fallbackWidth, alphaKey)`
for shell theme tokens (the optional `alphaKey` names the alpha token, e.g.
`"border-alpha"`), `Border.controlSpec(state, foreground, accent, urgent)` for
shared controls, and `Border.flat(color, width)` for a deliberate local border
that should not be overridden by the active theme. `Commons.Color.<section>.border` is the
flat first-stop color for consumers that cannot render full border specs.

## Hyprland templates

Hyprland theme output is generated from `default/themed/hyprland.lua.tpl`.
Use `hypr_gradient` for border values because Hyprland's Lua config wants a
Lua string for solid colors and a Lua table for gradients:

```lua
local active_border_color = {{ hypr_gradient hyprland_active_border accent }}
```

For a solid fallback this renders:

```lua
local active_border_color = "#7aa2f7"
```

For a gradient it renders:

```lua
local active_border_color = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 }
```

## gh and glow

`default/themed/glamour.json.tpl` renders a glamour style to
`~/.local/state/maitri/current/theme/glamour.json` on every theme set, so gh,
glow and other glamour-based Markdown renderers draw in the theme: headings on
the accent ramp, links in `link`, quote bars and rules in `border`, and code on
the shared syntax mapping.

maitri's fish config points them at it with two marked lines
(`# maitri:glamour-style`): `GLAMOUR_STYLE` when gh or glow is installed, and
`GLOW_STYLE` when glow is. Each is only set when it isn't already, so a style you
export yourself, from the session environment, `conf.d` or a universal variable,
wins. The file's path never changes, so gh and glow pick up a new theme on their
next run. One catch: glow ranks `GLOW_STYLE` above the `style:` key in its own
`glow.yml`, so to use a style from there, set `GLOW_STYLE` to it yourself or
drop the marked line.

## Zed, JetBrains and Emacs

Each editor gets a theme rendered from `colors.toml`, installed by its own
`maitri-theme-set-*` hook only when that editor is on the machine. None of the
hooks touch the editor's own settings, so pick the theme once:

- **Zed** — `maitri-theme-set-zed` writes `~/.config/zed/themes/maitri.json`
  (under `XDG_CONFIG_HOME` when it's set), and Zed reloads it live. Set
  `"theme": "maitri"` in Zed's `settings.json`.
- **JetBrains** — `maitri-theme-set-jetbrains` copies `maitri.icls` into
  `colors/` in every versioned IDE config dir under `~/.config/JetBrains/` (and
  Android Studio's under `~/.config/Google/`), with a light parent scheme on
  light themes. Pick `maitri` under Settings → Editor → Color Scheme. The IDE
  reads the file at startup, so a theme change shows after a restart.
- **Emacs** — `maitri-theme-set-emacs` installs `maitri-theme.el` into
  `themes/` under the dir Emacs uses: the XDG dir (`~/.config/emacs`) when it
  exists and none of `~/.emacs.d`, `~/.emacs` or `~/.emacs.el` do, otherwise
  `~/.emacs.d`, so a fresh machine gets `~/.emacs.d`. Load it from your init
  file:

  ```elisp
  (add-to-list 'custom-theme-load-path (locate-user-emacs-file "themes"))
  (load-theme 'maitri t)
  ```

  A running Emacs picks up new colours on the next `load-theme`.

## Neovim

`default/themed/neovim.lua.tpl` renders a Lazy plugin spec that loads maitri's
own colorscheme from `default/nvim/maitri-theme` and hands it the theme's
`colors.toml` values as `opts`. The colorscheme works out everything else from
those roles in Lua: diff, search and selection tints, the heading ramp (H1 in
`accent`, each lower level a step toward `foreground`, all bold), float and
border colors, the lualine theme and `g:terminal_color_0..15`. It starts from
the theme's `selection` for Visual, `border_focus` for float borders, `border`
for window separators, and `hint`, `link` and `comment`, so Neovim and the
other apps begin from the same values. A `link` within 60° of the accent, a
`hint` too close to a diagnostic color, a `selection` under 1.3:1 against the
background or a `border_focus` that's just the accent is
replaced with what the colorscheme works out from the base roles, and any of
them that falls under its floor on Neovim's own surfaces is moved as described
below, so on dark themes `comment` reads a shade lighter in Neovim than
elsewhere.

Floats, popup menus, the statusline and code blocks sit on their own surface,
stepped 1.22:1 off `background`, so they read as separate without leaning on
their borders. Light themes step down from `dark_background`, with the
cursorline at 1.16:1. Dark themes step up from `background` toward
`lighter_background` (when it's lighter than the background and clear of
`foreground`) and then `foreground`, which keeps them dark. On dark themes the
cursorline sits a further 1.05:1 above the float, so a window with a raised
background still shows it, chips and section blocks 1.1:1 above, and `muted`
lines are lifted to 2:1 on the float so scrollbars and indent guides survive
there. Any text color (`accent`, `comment`, `hint`, `link` and the syntax
colors) that falls under 4.5:1 on the hardest text surface (the float on
light themes, the cursorline on dark ones) is moved toward `foreground` until
it clears that, so a user theme with a pale `orange` still reads. The float
border is moved toward `accent` (toward `foreground` on light themes) until it
clears 3:1 on the float. The terminal colors Neovim hands to
`:terminal` stay exactly as the theme sets them. When `accent` sits close to
`red`, `orange`, `cyan` or `green`, diagnostic hints use `magenta` (or `blue`)
instead, and lualine's other modes step off any hue that matches the accent,
so a hint never looks like a warning.

`~/.config/nvim/lua/plugins/theme.lua` links to the rendered file, and the
`theme-hotreload` plugin swaps it when the theme changes. That reload finds
the colorscheme by the spec's name, `maitri-theme`, so keep the name stable.

To change the colorscheme for every theme, copy the template to
`~/.config/maitri/themed/neovim.lua.tpl` and point its `dir` at your own copy
of `default/nvim/maitri-theme`.

## Launcher icons

`default/icons/` holds maitri's launcher icons, one file per app, named after
the `Icon=` key in that app's `.desktop` file (`vscode.png` for `Icon=vscode`,
`Alacritty.png` for `Icon=Alacritty`). Icons are 256px PNGs with every
ancillary chunk stripped; an SVG named the same way works too. A PNG that isn't
square at a size the hicolor theme lists (16 to 512) is skipped.

A theme can have its own variants in `default/icons/<theme>/`, named the same
way, with a base icon for each. For the current theme (`theme.name` in
`~/.local/state/maitri/current/`), `maitri-icons-set` uses that theme's variant
of an icon when there is one and the base icon otherwise; daybreak has no
folder, so it uses the base set. The launchers keep the same `maitri-<key>`
names whichever variant is in use, and `maitri-theme-set` runs
`maitri-theme-set-icons` on every theme change, which copies the new theme's
variants over them. It does nothing unless icons are applied.

The set is opt-in, from Appearance > App Icons in the menu or the commands:

- `maitri-icons-set` walks the launchers the way the desktop resolves them: the
  user dir (`$XDG_DATA_HOME/applications`, or `~/.local/share/applications`)
  first, then each `$XDG_DATA_DIRS/applications`. It reads only the
  `[Desktop Entry]` group. For every launcher the menu shows (no
  `NoDisplay=true` or `Hidden=true` there) whose `Icon=` key has a file in
  `default/icons/` (a trailing `.png`, `.svg` or `.xpm` on the key is ignored),
  it copies the icon into the user's icon theme as `maitri-<key>`
  (`$XDG_DATA_HOME/icons/hicolor/256x256/apps/maitri-vscode.png`, or
  `scalable/apps/` for an SVG) and points each `Icon=` line with that key at
  the name. Nothing refers to `$MAITRI_PATH`, so a swap keeps working through
  `maitri dev link`, `maitri dev unlink` and package updates. A launcher in a
  system dir gets a copy in the user dir; one already in the user dir is edited
  in place after its original is saved.
- Running `maitri-icons-set` again swaps launchers installed since, and
  launchers whose icon was put back by hand or by `maitri-refresh-applications`
  (which runs it again itself when a swap is on). It also keeps each copy in
  step with its system launcher: an app update refreshes the copy, and an app
  that's gone takes its copy with it. A copy you edited is left as you wrote it;
  if its app is gone, only its icon goes back. It writes the manifest after
  every change, so a run cut short leaves nothing restore can't find, and it
  stops without touching anything when `default/icons/` is missing. Each run
  also refreshes the icon copies from `default/icons/`, so new icon art from an
  update reaches them, and removes copies no swap uses anymore. It never
  overwrites or removes an icon file it didn't write, and skips a launcher
  whose `maitri-<key>` name such a file already takes, and it touches the icon
  theme dir whenever a copy changes, so GTK rescans it. Swaps made before icons
  were copied, which point at an absolute path, are moved over to the names. A
  launcher whose icon has left the set (after `maitri dev unlink` from a branch
  that added it, say) goes back the way restore would put it.
- `maitri-icons-restore` undoes every swap still in place, removes the icon
  copies, and clears the record. Given desktop file names (`maitri-icons-restore code`, with or
  without `.desktop`), it undoes only those.
- Removing a swapped app from the launcher's Remove action drops its swap
  first, along with the copy even if you edited it, so the app itself is
  uninstalled rather than just the icon override.

The record lives in `~/.local/state/maitri/icons/`:

- `manifest`: one tab-separated line per launcher it changed,
  `<desktop file name>\t<created|replaced>\t<icon name>\t<sha256>`, where the
  hash is of the launcher as `set` wrote it, or `-` when a copy from before the
  hash column had already been edited. On its first run `set` hashes three-field
  lines from before that column, comparing each copy with its system launcher.
- `originals/<desktop file name>`: the user-dir launcher as it was before a
  `replaced` swap.
- `copies`: the icon files it copied into the icon theme, one path per line.

Restore only touches a launcher whose `Icon=` still points at the recorded
icon name; anything else changed since is left as it is. When the launcher
still matches its hash, it deletes a `created` copy and moves a `replaced`
original back. When it was edited after the swap, or its original is missing,
only the `Icon=` lines go back to the key, so the edits stay. Restoring some
launchers removes only the icon copies the remaining swaps don't use.

## Fcitx candidate window

The input method's candidate window is drawn by Fcitx's classicui, from `default/themed/fcitx5-theme.conf.tpl`. `maitri-theme-set-fcitx5` copies the rendered file to `~/.local/share/fcitx5/themes/maitri/theme.conf`, links fcitx5's neutral grey page and menu glyphs beside it, and asks a running Fcitx to reload classicui without starting one. Setup and the migration run it with `--activate`, which also points `Theme` and `DarkTheme` in `~/.config/fcitx5/conf/classicui.conf` at `maitri`, writing through a symlinked file. It replaces only fcitx5's stock `default` and `default-dark`, which a configtool save writes even when only the font changed, so a theme the user installed is kept. Theme switches never reselect it, so choosing fcitx5's own theme afterwards sticks.

## Qt apps

Qt apps are themed by the qtengine platform theme (`QT_QPA_PLATFORMTHEME=qtengine` in `default/hypr/envs.lua`), configured by `~/.config/qtengine/config.json`, seeded from `config/qtengine/config.json`. Its `colorScheme` points at `~/.local/state/maitri/current/theme/qtengine.colors`, a KDE color scheme rendered from `default/themed/qtengine.colors.tpl`; a theme can ship its own `qtengine.colors` instead. qtengine layers `~/.config/kdeglobals` under that file, so the template defines colour roles for both normal and inactive groups. KColorScheme selects an existing inactive subgroup instead of the normal group; omitting one would let a KDE install supply its unfocused-window colours. Content (lists, text fields, editors) sits on `background`, the color a theme's hues are drawn against in the terminal, and the window chrome around it on `dark_background`.
Switching themes needs no retint for the palette. The first Qt process to start (normally the shell) claims `org.qtengine.ConfigWatcher` on the session bus and watches the config and the color scheme file; swapping in the new theme directory replaces the file, and that process tells every Qt app to reload. QWidget apps repaint with the new palette; Qt Quick apps only pick it up at their next launch. KDE apps that choose Breeze and their own color scheme are left to do so.

The icon theme lives in the config rather than the theme, so `maitri-theme-set-qt` writes `Adwaita`, the icons every theme uses as GTK does, into `.theme.iconTheme` on each switch, leaving the rest of the file alone. That write also makes running apps reload their icons. Native file dialogs are delegated to the XDG desktop portal (`misc.dialogTheme`), and `config/xdg-desktop-portal/hyprland-portals.conf` sends the file chooser to Files (`folio chooser`), falling back to the GTK one where Files doesn't provide it, so Qt and GTK apps alike get Files' Open and Save dialogs.

## App icons

The launcher and dock show an **icon set**: a directory of app icons, picked on its own with `maitri icons set <name>` or _Appearance > Icons_, which opens the picker the theme switcher uses over one large preview per set (`maitri-icons-switcher`). A set and a theme are separate choices. The set says what each icon looks like, the theme says which colors it is drawn in, and a theme ships no icons of its own.

Each file in a set is named after the `Icon=` of the desktop entry it is for, so a set may draw any app:

- `<icon name>.svg.tpl` is a template, drawn in the current theme's colors and redrawn on every theme switch.
- `<icon name>.svg` is a finished drawing, used as it is under every theme.

Print Settings asks for the `printer` device icon, so its file is `printer.svg.tpl`; it shows in the launcher and dock, while GTK apps keep reading the icon theme's printer.

A titlebar shows the icon its window's desktop entry names in `X-maitri-Titlebar-Icon` in place of its `Icon=`, when the entry has one and that icon is installed (`maitri-hyprland-titlebars` reads it). It is for an icon drawn as a window of its own, which on a titlebar is a window inside a window: an agent's launcher icon is its logo in a terminal window, so `maitri-agent-claude.desktop` names `maitri-agent-claude-logo`, the logo alone; `foot.desktop` names `maitri-terminal-logo`, the terminal prompt and cursor without a window; `Activity Monitor.desktop` names `btop-logo`, an activity pulse without a window; and Herdr names `herdr-app`, the ram its desktop app already has. A set draws such an icon as it does any other, in a file named after it (`maitri-agent-claude-logo.svg.tpl`); under a set that doesn't draw it the titlebar shows the entry's `Icon=`. The launcher and dock never read the key. A new agent launcher gets a `-logo` drawing in each built-in set beside its framed one.

| Set | Where | What it draws |
|-----|-------|---------------|
| `papercraft` (the default) | `icons/papercraft/` | maitri's own apps (Files, Omacut, Omasnap, Hype, Omawrite, Omacalc, Gliff, Plain, Monologue, Signed, Fantasi, Flowtunes and Game Vibes), the launcher's Terminal, Browser, Agent and Activity Monitor (btop), the launchers signing in to an agent, installing a harness, or setting up a local model adds (Claude Code, Codex, Grok Build, every other harness, and every local model vendor, each with a `-logo` drawing for its floating titlebar), the desktop AI apps (Amp Desktop, Antigravity, ChatGPT, Claude Desktop, Grok Build, Grok Bot, Herdr's desktop app, Hermes, LM Studio, OpenClaw, OpenCode Desktop, Perplexity and T3 Code), the other apps a fresh install puts in the launcher (Image Viewer, Media Player, Media Viewer, Document Viewer, Disks, Print Settings, CUPS, Fcitx, Limine Snapper Restore, Foot, Neovim, Pinta, the full LibreOffice suite, Aether, LocalSend, Obsidian, Superwhisper, Herdr, cliamp and disktree), and the apps known by their logos: Google Chrome, Chromium, Signal, Slack, 1Password, Tailscale, Vim, the default web apps (Basecamp, HEY, Discord, WhatsApp, X, YouTube, Spotify, Netflix, Zoom, and Google Contacts, Maps, Messages and Photos, and China's Bilibili, Weibo and Amap, with Qwen and DeepSeek drawn by their harnesses' icons), and the optional installs maitri offers (Firefox, Brave, Brave Origin, Microsoft Edge, Zen Browser, Ladybird, VS Code, Zed, Sublime Text, Helix, Emacs, Alacritty, Ghostty, Kitty, Dropbox, Bitwarden, Notion, Docker, DingTalk, Microsoft 365 web apps, Kdenlive, Moonlight, OBS Studio, RAWmakase, the Spotify app, WeChat, Steam, RetroArch, Minecraft, Battle.net, Lutris, Heroic, GeForce NOW, Xbox Cloud Gaming and Windows). Herdr's desktop app and the other GUI AI apps are their marks on their own, as the terminal window is for the CLI harnesses and local models. A logo keeps its own shape and takes the theme's colors: the logo in the main color, and its details and what it leaves open pale, as the white in the logos themselves; the highlight is left to the rest of the set. The intent is that everything maitri launches with or offers to install has an icon in the set. |
| `arcade` | `icons/arcade/` | The same apps as Papercraft, as 8-bit pixel art on a 16 by 16 grid, in the theme's colors. An example of a second look to switch to. |
| `original` | nowhere; it is the set with nothing in it | Nothing, so every app shows the icon its package installed. |
| the user's own | `~/.config/maitri/icons/<name>/` | Whatever it holds. Written by hand, or cloned by `maitri icons install <git url>`, which names the set after the repo without a leading `maitri-` and a trailing `-icons`. |

A set draws only what it holds; an app it has no file for shows its packaged icon. A user's set with the name of a built-in one is laid over it icon by icon, so `~/.config/maitri/icons/papercraft/plain.svg.tpl` redraws just Plain in the default set, and a finished `.svg` there replaces the built-in template of that name. `maitri icons list` lists the sets, `maitri icons current` names the one in use (`~/.local/state/maitri/current/icons.name`; the default until one is picked), and `maitri icons remove` deletes one of the user's, falling back to the default when it was in use. Custom sets are handled the way custom themes are: `maitri icons install` clones a git repo into `~/.config/maitri/icons/` (through a staging dir, so a clone that fails leaves the set that was there; it replaces only a set it cloned before that holds no work of the user's own (uncommitted or stashed changes, or commits no remote has, on a branch or a detached `HEAD`), and refuses one the user wrote or linked in), `maitri icons extras` lists the cloned ones, and `maitri icons update` (_Update > Extra Icons_) pulls them and draws the set in use again. The default set is not a package of its own; it ships in `icons/` with the rest of maitri.

A set shows in the picker by its `preview.png` (or `.jpg`, `.jpeg`, `.webp`), 2560 by 1440 in full color for the built-in ones, as a theme's preview is, with the icons kept to the middle since the picker fills its frame and crops the sides; the user's goes ahead of the built-in set of its name. A set that came without one gets a sheet of its icons drawn in the current theme by `maitri-icons-preview`, cached under `~/.cache/maitri/icons-selector/` until an icon of the set or a color of the theme changes. The built-in previews are drawn the same way, in Tokyo Night: `maitri-icons-preview icons/<set> icons/<set>/preview.png themes/tokyo-night`. Original's shows the apps' own icons.

Nothing in a set is run: only its `*.svg` and `*.svg.tpl` files are read, and templates only have their color tokens filled in. A set cloned from a git repo (one with a `.git` directory, as with themes) has its symlinks left out, since they point wherever its author chose.

`maitri-theme-set-icons` draws the set in use. Drawing never holds up a theme switch: it runs alongside the terminal restarts once the shell has the new palette (and directly when a theme is set headless), so the dock's icons change with it, and `maitri icons set` runs it straight away. Draws run one at a time under `current/.icons.lock`, and each reads the set and theme once it holds the lock, so the last to run draws what is current; `maitri icons set` writes `icons.name` under the same lock, and `maitri icons remove` removes a set and clears a selection of it under that lock too. It renders the templates with `maitri-theme-set-templates --icons` into a scratch dir and renames each icon over its predecessor in `~/.local/state/maitri/current/icons/`, so anything reading an icon mid-switch gets the old one or the new one. Each is linked once by name into `$XDG_DATA_HOME/icons/hicolor/scalable/apps/` (`~/.local/share` by default), ahead of the icon the package installs in `/usr/share`; the links never change, so no icon cache needs rebuilding. An icon the user put there themselves is never replaced. An icon the set in use no longer draws is removed with its link, which brings the packaged icon back: after a switch to a set without it, or under a theme whose colors can't be read. Last it writes `current/icons.revision`, which the shell's app library watches: it rescans its icons and adds the revision to those icons' URLs, so the menu and dock redraw them. The dock keeps each icon until its successor has loaded and fades the new one in over the same 250ms as the bar's palette.

The icons don't use palette keys directly, because a key means different things across themes: `magenta` is Tokyo Night's violet but Gruvbox's and Nord's pink, and `bright_foreground` is the lightest color of a dark theme but the darkest of a light one. `maitri-theme-icon-palette` derives roles from the palette instead, and templates may use them like any other key:

| Role | Drawn from |
|------|------------|
| `icon_main` | `accent`, or `blue` when the accent is grey or too close to the paper |
| `icon_main_end` | `icon_main` mixed 30% toward the paper, for gradients |
| `icon_mark` | handles, cursors and keys: the theme's violet, else its amber, else its most vivid other color, else a mid grey |
| `icon_paper` | `bright_foreground`; `background` in a light theme |
| `icon_body` | `background`; `lighter_background` in a light theme |
| `icon_edge` | `muted` |
| `icon_ink` | `dark_foreground` |
| `icon_shadow` | `darker_background`; `dark_background` mixed toward `foreground` in a light theme |
| `icon_contrast` | what stands out most on the paper: `icon_shadow` in a dark theme, `foreground` in a light one |
| `icon_red`, `icon_orange` | `red` and `orange`, whatever their hue; drawn from the accent's strength when the theme has none |

A theme picks any role itself by setting it in `colors.toml` (for example `icon_mark = "#bb9af7"`); that is all a theme says about icons. Any theme gets a best guess, a custom one that only sets its accent, background and foreground included: colors written as `rgb()`, `rgba()`, `0xAARRGGBB` or `#rrggbbaa` are read as `#rrggbb`; a neutral the palette leaves out, or sets to the same color as its neighbor, is mixed from the background and foreground; and a palette that names no hues of its own gets its accent turned 40 degrees for the highlight. Under a theme whose background, foreground or accent can't be read as a color, templates are not drawn and those apps show their packaged icons; a set's finished `.svg` icons still show.

## Adding or overriding theme files

- Add palette values to `themes/<name>/colors.toml`.
- Hand-written overrides work everywhere except a `.lua`, a terminal config or a `vscode.json` in a theme cloned from a git repo; see [What an installed theme may not ship](#what-an-installed-theme-may-not-ship).
- Prefer generated files when the theme can be expressed with templates.
- Add a hand-written file in `themes/<name>/` only when that theme needs to
  override the generated output entirely.
- Add a new built-in template under `default/themed/<file>.tpl` when every
  theme should generate that file.
- Add a user-wide template under `~/.config/maitri/themed/<file>.tpl` when a
  local customization should apply across themes.

When changing templates or theme helpers, run focused tests such as:

```bash
./test/cli
./test/shell
```
