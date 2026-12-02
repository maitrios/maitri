# Themes, Backgrounds, and Fonts

Read this before changing themes, backgrounds, fonts, theme colors, app icons, or the boot screen.
Making a new theme follows the maitri-make-theme skill.

## Theme Commands

```bash
maitri theme list              # Show available themes
maitri theme current           # Show current theme
maitri theme set <name>        # Apply theme ("Spark" and "spark" both work)
maitri theme bg next           # Cycle background
maitri theme bg set <path>     # Use any image or video as the background
maitri theme bg intro <enable|disable>  # Background intros
maitri theme install <url>     # Install from git repo
```

<<<<<<< HEAD
## Making a New Theme

1. Create a directory under `~/.config/maitri/themes`.
2. See how an existing theme is done via `/usr/share/maitri/themes/ember`.
3. Download a matching background (or several) from the internet and put them in `~/.config/maitri/themes/<name-of-new-theme>/backgrounds/`.
4. When done with the theme, run `maitri theme set "Name of new theme"`.

Additional user backgrounds for any theme (stock or custom) go in
`~/.config/maitri/backgrounds/<theme-slug>/`.

## What a Theme Installed From a Repo May Not Contain

A theme the user wrote by hand in `~/.config/maitri/themes` is unrestricted, as
are maitri's own themes. From a theme cloned by `maitri theme install`, maitri
drops only what runs code: any `*.lua` (Hyprland requires a theme's
`hyprland.lua` and `gum_env.lua` at login, Neovim loads `neovim.lua` at startup),
the terminal configs `alacritty.toml`, `foot.ini`, `ghostty.conf` and
`kitty.conf` (each names the program the terminal launches), `vscode.json`
(names a VS Code extension to install), `emacs-theme.el` (Elisp Emacs runs
when it loads the theme) and `glamour.json` (gh and glow print its prefixes to
the terminal as they are). Those are regenerated from `colors.toml`
through `$MAITRI_PATH/default/themed/*.tpl`, and named on stderr.

Everything else a cloned theme ships is kept, including `btop.theme`,
`helix.toml`, `icons.theme`, `keyboard.rgb`, `shell.toml` and the Zed and
JetBrains themes (`zed.json`, `jetbrains.icls`), which are only colour.
maitri tells a cloned theme from the user's own by the `.git` directory a clone
leaves behind.
=======
Additional user backgrounds for any theme (stock or custom) go in
`~/.config/maitri/backgrounds/<theme-slug>/`.

A theme installed from a git repo keeps everything but what runs code: its
`*.lua`, terminal configs, and `vscode.json` are regenerated from its
`colors.toml` instead, and named on stderr.
>>>>>>> upstream

To change how maitri themes an app for every theme, write the template rather
than the theme: `~/.config/maitri/themed/<config-name>.tpl` overrides the
built-in one. See `docs/theming.md` in the maitri repo.

## Customizing a Stock Theme

Never edit stock themes under `/usr/share/maitri/themes/` — changes are lost
on update. Two safe options:

**Overlay (preferred for small tweaks):** create a user theme directory with
the SAME slug containing only the files you want to change. When the theme is
applied, the stock theme is copied first and your files win on top:

```bash
mkdir -p ~/.config/maitri/themes/ember
cp /usr/share/maitri/themes/ember/colors.toml ~/.config/maitri/themes/ember/
# Edit the copied colors.toml, then re-apply:
maitri theme set ember
```

**Fork:** copy the whole stock theme under a new name for a fully independent
variant:

```bash
cp -r /usr/share/maitri/themes/ember ~/.config/maitri/themes/ember-custom
# Edit ~/.config/maitri/themes/ember-custom/, then:
maitri theme set ember-custom
```

## Fonts

```bash
maitri font list               # Available fonts
maitri font current            # Current font
maitri font set <name>         # Change the monospace font used everywhere
maitri font cjk [jp|kr|sc|tc|hk|default]  # Glyph forms for Chinese, Japanese, and Korean text
```

`maitri font list` shows installed Nerd Fonts; a new one comes from the menu's Install > Style > Font, or `maitri install font <display-name> <package> <family>`.

## App Icons

Icon sets are chosen apart from themes:

```bash
maitri icons list
maitri icons set <name>
maitri icons install <git-repo-url>
```

## Branding

The boot splash, its disk-unlock prompt and the login screen follow the theme's colors on their own. On Apple Silicon the disk-unlock prompt keeps maitri's default look, and nothing themes it.

```bash
maitri branding about <image|text|reset> # The logo shown by About (maitri launch about)
maitri branding screensaver <image|text|reset>
```

Install > Style > Font installs another Nerd Font (Cascadia Code, Fira Code, Inconsolata, Victor Mono and more) and switches to it.

## Launcher Icons

```bash
maitri icons set               # Swap launcher icons for apps in maitri's icon set
maitri icons restore           # Put the original icons back
```

Off by default. `set` writes overrides into `~/.local/share/applications/` and
never touches `/usr/share`. Run `set` again after installing an app to pick it up;
it also refreshes overrides after app updates and drops the ones for removed apps.
`restore` keeps any edits made to a launcher after the swap and only puts its icon back.
