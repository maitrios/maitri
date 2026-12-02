---
name: maitri-contribute
description: >
  Report a maitri bug, suggest a feature, ask a support question, or submit a fix to maitrios/maitri. Covers diagnostics, duplicate searches, user approval before filing, and pull requests.
---

# Contributing to maitri

maitri lives at https://github.com/maitrios/maitri and grew from Omarchy <!-- rebrand:keep -->
(https://github.com/basecamp/omarchy). Route requests to the right place:

- **Verified bugs** -> GitHub issues on maitrios/maitri, labelled `bug`.
- **Feature ideas and suggestions** -> a GitHub issue on maitrios/maitri,
  labelled `enhancement`.
- **Questions** ("is this a bug?") -> a GitHub issue on maitrios/maitri,
  labelled `question`.
- **Bugs in code maitri shares with Omarchy** (the shell, Hyprland config, <!-- rebrand:keep -->
  themes engine) may already be reported upstream; check there before filing.

## Is It Even maitri's Bug?

Be strict here. maitri is a configuration layer over Arch Linux, so a bug inside a third-party application — a file manager, a browser, a GNOME or Qt library — is almost always an upstream bug in **that** project, not in maitri.

maitri's sphere of control is roughly:

- the `maitri-*` commands
- the Quickshell shell and its plugins
- the Hyprland and terminal configuration it ships
- its themes
- its install and migration scripts
- how it packages and configures what it installs

A bug in a program maitri merely installs is **not** a maitri bug unless maitri's own packaging or configuration is implicated. If it is not maitri's, say so and stop. Suggesting the right upstream project is useful; filing there yourself is not part of this.

## Three Conditions, All Required

1. **The issue and label match the evidence.** Use `bug` only for a verified maitri bug.
2. **The user has explicitly agreed.** Show them the exact title and body you propose, and wait for a yes. Never file unprompted.
3. **The machine can file it** — `gh auth status` must succeed. If `gh` is missing or unauthenticated, do not install or authenticate it. Say so, and hand the user the finished text to submit themselves.

## Gather the Details

The bug template asks for system details (CPU, GPU, maitri version), a description with steps to reproduce, and diagnostics:

```bash
maitri version

# Generate the diagnostic log (also written to /tmp/maitri-debug.log)
maitri-debug --print --no-sudo

# The interactive command can display the log or save a local copy.
```

**Capture the problem on screen.** A screenshot or short recording of the bug is often worth more than the description: `maitri capture screenshot region`, or `maitri screenrecord --fullscreen` and `maitri screenrecord --stop-recording`. Keep recordings short and focused on the misbehavior. When the bug or feature is visual, save the capture and give the user its path so they can attach it through GitHub.

For screen-recording failures specifically, rerun with `MAITRI_SCREENRECORD_DEBUG=true` and paste the contents of `$XDG_RUNTIME_DIR/maitri-screenrecord.log` (or `${XDG_STATE_HOME:-$HOME/.local/state}/maitri/maitri-screenrecord.log` without a session runtime directory).

## Search Before Filing

A duplicate issue costs a maintainer more time than no report at all.

```bash
gh search issues --repo maitrios/maitri "<program> <symptom>"
gh issue list --repo maitrios/maitri --state all --search "<distinctive words>"
```

Search on the program, the symptom, and distinctive details (an error message, a symbol from a backtrace) — not on the wording of the title you were about to write.

`gh search issues` accepts only `open` or `closed` for `--state`, and errors on anything else. Leaving it off searches both, which is what you want here.

Include **closed** issues. A matching issue closed as fixed, when the bug still reproduces on a current system, is a regression — and reporting that is worth far more than another duplicate.

## Adding to an Existing Report

If a plausible match comes back, read it properly first:

```bash
gh issue view <number> --repo maitrios/maitri --comments
```

Confirm it is genuinely the same failure. The same program misbehaving is not the same bug if the trigger or the cause differs.

If it is the same, add to that issue rather than opening a new one — but only when you have something the thread does not already contain: a different reproduction, a symbolized stack where it has none, a narrower trigger, a version where it regressed. A comment that only says the bug happens to you too is noise. If that is all you have, tell the user so and file nothing.

```bash
gh issue comment <number> --repo maitrios/maitri --body "..."
```

## Filing a New Issue

Only when the search turns up nothing that matches:

```bash
gh issue create --repo maitrios/maitri --title "..." --body "..."
```

Include what happened, what was expected, steps to reproduce, system details, and the relevant excerpt from the local debug log. Give the user the path to any capture and full log they need to attach.

## Signing

End the issue or comment with a line naming the model and agent harness that produced it, so a human reader knows it was machine-authored:

> Filed by \<model name\> via \<agent harness\>.

Use your actual model and harness names. If you are not certain of them, say so plainly rather than inventing a version string.

## Submitting a PR

Never develop against `/usr/share/maitri`. Clone a working copy instead:

```bash
gh repo fork maitrios/maitri --clone
cd maitri
```

Follow the repository's own `AGENTS.md` for style, testing, and commit conventions — it is the authority on contributions. Keep commits atomic, run `./test/all` before pushing, and open the PR with `gh pr create`. A PR that fixes a visual problem or adds a visual feature includes screenshots or a screencast of it, before and after when something changed, attached through GitHub.
