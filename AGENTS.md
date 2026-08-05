# Working in this repo

[README.md](README.md) explains how to *install* these dotfiles. This file
explains how to work on a machine where they are **already** installed, which is
the situation an agent is almost always in. It answers two questions: where does
this file really live, and what has to happen for a change to it to reach the
other machine.

## The one fact that explains most of the surprises

Every config path under `~` is a symlink into this repo, so **editing a live
config file edits the git worktree**. There is no copy step and no sync daemon.
`~/.config/tmux/tmux.conf` and `<repo>/tmux/.config/tmux/tmux.conf` are one
file, and the moment it is saved the repo has an uncommitted change.

The corollary is that the edit is live on that machine *immediately*, and on the
other machine *never* — until someone commits, pushes and pulls.

## Two checkouts, two paths

|      | checkout          | user   |
| ---- | ----------------- | ------ |
| mini | `~/code/dotfiles` | `nunu` |
| Air  | `~/dotfiles`      | `mike` |

Same repo (`git@github.com:mi-xu/dotfiles.git`), different absolute paths. Never
hardcode one. `git -C ~/code/dotfiles ...` fails on the Air, and the failure
reads as "the Air isn't using this repo" — which is false, and has been
concluded here before.

Resolve it rather than guessing. This works from any linked path, on either
machine, for both link granularities below:

```bash
git -C "$(readlink -f ~/.config/tmux)" rev-parse --show-toplevel
```

## The `ls -l` trap

Three packages link a **directory**; two link a **single file**:

| package  | link                                                            | granularity |
| -------- | --------------------------------------------------------------- | ----------- |
| nvim     | `~/.config/nvim` → `<repo>/nvim/.config/nvim`                    | directory   |
| tmux     | `~/.config/tmux` → `<repo>/tmux/.config/tmux`                    | directory   |
| ripgrep  | `~/.config/ripgrep` → `<repo>/ripgrep/.config/ripgrep`           | directory   |
| starship | `~/.config/starship.toml` → `<repo>/starship/.config/…`          | file        |
| claude   | `~/.claude/statusline.sh` → `<repo>/claude/.claude/statusline.sh`| file        |

For the directory ones, `ls -l ~/.config/tmux/tmux.conf` reports **a regular
file**. The symlink is one level up and the listing hides it entirely. That
looks like "this file is not tracked", which is wrong, and is the specific
mistake this document exists to stop. Use `ls -ld` on the *directory*, or
`readlink -f` on the file.

Granularity has a second consequence. A **new** file added to `nvim/`, `tmux/`
or `ripgrep/` shows up on the machine immediately, because the whole directory
is a single link. A new file added to `starship/` or `claude/` does **not** —
those are leaf links, and it takes a re-stow (`stow -t ~ claude`) to create the
new one. Stow folds rather than replaces, so `~/.claude` and `~/.config` stay
real directories full of machine-local state, and stowing or unstowing leaves
that state alone.

## Live state lives inside the worktree

TPM installs tmux plugins to `~/.config/tmux/plugins/`, which resolves through
the symlink to `<repo>/tmux/.config/tmux/plugins/` — inside the repo. It is
gitignored, and tmux is the only package that keeps installed state in the
worktree.

**`git clean -xfd` here deletes every tmux plugin.** They come back with
`prefix + I`, but nothing warns first.

README's setup step clones tpm to `~/.tmux/plugins/tpm`, and both machines do
have a copy there. The plugin set tmux actually loads is the one under
`~/.config/tmux/plugins/`.

## What the repo does not ship

Tracked: nvim, tmux, starship, ripgrep, the Claude Code status line script, the
Brewfile, `.wezterm.lua`.

Untracked, but depended on:

- `~/.local/bin/tmux-fork-claude` — called by `tmux.conf` at `prefix f`. Present
  on both machines; if it goes missing the binding fails quietly.
- `~/.local/bin/devtools-sync-check` — the drift reporter README points at.
  Present on both machines.
- `~/.claude/settings.json` — deliberately divergent per machine; README says
  why. It is also what points Claude Code at the tracked `statusline.sh`.
- `~/.zshrc` — deliberately per-machine. It exports `RIPGREP_CONFIG_PATH`,
  without which the ripgrep symlink does nothing at all.

"It is in the repo" and "it works on this machine" are independent facts. Check
both.

## `.wezterm.lua` is not a stow package

It is a tracked file at the repo *root*, outside every package directory, so
`stow -t ~ nvim tmux starship ripgrep claude` never touches it. The two machines
disagree about it and are not in sync:

- mini: `~/.wezterm.lua` → `/Users/nunu/code/dotfiles/.wezterm.lua`, hand-linked
  with an absolute path (the only absolute link in the setup), 391 bytes.
- Air: a plain regular file, not linked to anything, 429 bytes and different
  content.

So changes to the tracked `.wezterm.lua` reach the mini and never reach the Air.
Nothing currently reconciles this; treat it as a known open edge rather than
something to "fix" silently.

## Propagating a change

```bash
# 1. edit — you are already editing the worktree
# 2. commit from whichever path this machine uses
git -C ~/code/dotfiles commit -am "..."   # mini;  ~/dotfiles on the Air
git -C ~/code/dotfiles push
# 3. pull it through
ssh air 'git -C ~/dotfiles pull --ff-only'
```

Then reload, because a pull rewrites the file but nothing re-reads it:

| config             | reload                                            |
| ------------------ | ------------------------------------------------- |
| tmux               | `tmux source-file ~/.config/tmux/tmux.conf`, or `prefix r` |
| nvim               | restart nvim                                      |
| ripgrep, starship  | restart the shell                                 |
| Claude status line | next render, no action                            |

Commits here are prose: an imperative subject, then a body saying why, what was
considered instead, and what was deliberately left undone. `git log` is the
reference. Commits go straight to `main`; the history is linear and there are no
branches.

## Working across the ssh boundary

`ssh air '<command>'` runs non-interactively, and that shell's PATH is

```
/Users/mike/.cargo/bin:/usr/bin:/bin:/usr/sbin:/sbin
```

with **no `/opt/homebrew/bin`**. So `command -v stow`, `command -v rg` and the
same for anything else brew-installed all return nothing, and the honest reading
of that is "not installed on the Air" — which is false. stow 2.4.0 is on both
machines.

Use `ssh air 'zsh -lic "..."'` when the real environment matters, or test the
path directly with `[ -x /opt/homebrew/bin/stow ]`. Both false negatives above
were produced in this repo by trusting `command -v` over ssh.
