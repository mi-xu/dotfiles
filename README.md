# Dotfiles

Portable configuration files for nvim, tmux, starship, ripgrep, Claude Code,
and Codex.

Configuration management here is GNU Stow plus a `Brewfile` -- symlinks and a
declared tool list, with drift between the two machines reported by
`~/.local/bin/devtools-sync-check`. [NIX.md](NIX.md) records why that is not
nix-darwin, what a migration would look like, and what would change the answer.

This file covers **installing** the dotfiles. For working on a machine where
they are already installed -- which path is really which, what the symlink
granularity implies, and how a change reaches the other machine --
see [AGENTS.md](AGENTS.md).

## Prerequisites

### Tools

The tool list is executable. [`Brewfile`](Brewfile) is the source of truth: it
carries every dependency, the minimum version each config assumes, and why the
dependency is there at all.

```bash
cd ~/dotfiles
brew bundle check --verbose --no-upgrade   # name what is missing, change nothing
brew bundle install                        # install it
```

`--no-upgrade` is what makes that check answer "is anything missing" instead of
"is anything missing *or* a point release behind". Without it every stale
formula on the machine reads as a failure, and a check that always fails is one
you stop reading.

`git` 2.48+ is required too but is deliberately not in the Brewfile: Apple's
`/usr/bin/git` satisfies it on a machine that never installed the formula, and
a Brewfile entry cannot express "from either source".

### Fonts

A [Nerd Font](https://www.nerdfonts.com/) is required for icons in starship and
nvim. Either route works, which is the other reason the Brewfile stays quiet
about it:

```bash
brew install --cask font-jetbrains-mono-nerd-font
```

or drop the `.ttf` files straight into `~/Library/Fonts`.

### Tmux Plugin Manager (TPM)

Required for tmux plugins to work:

```bash
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

After installing, open tmux and press `prefix + I` to install plugins.

Note where those plugins land: because the config lives under `~/.config/tmux`,
tpm installs into `~/.config/tmux/plugins/`, which is inside the stow package
and therefore inside this repo's worktree. It is gitignored, and it is the only
installed state the repo carries. `git clean -xfd` deletes it; `prefix + I`
puts it back.

## Installation

### Using GNU Stow (Recommended)

```bash
brew install stow
cd ~/dotfiles
stow -t ~ nvim tmux starship ripgrep agents claude
```

**Optional, macOS-with-a-GUI only:** `aerospace` (tiling window manager config).
Do not include it in the line above on a headless or Linux machine; on a
qualifying one run `stow -t ~ --no-folding aerospace` (the flag keeps
machine-local `.bak` files out of the repo) and `brew install --cask
nikitabobko/tap/aerospace`. Currently the Air only. See AGENTS.md.

Re-run `stow -t ~ agents claude` after pulling a commit that adds a **new**
shared skill -- each harness sees each skill through its own directory link, so
an added one has no link until Stow makes it. Edits inside an existing skill
need nothing.

`-t ~` matters when the repo is not a direct child of `$HOME` (the mini keeps it
at `~/code/dotfiles`); stow otherwise targets the repo's parent directory.

### Manual Symlinks

```bash
ln -s ~/dotfiles/nvim/.config/nvim ~/.config/nvim
ln -s ~/dotfiles/tmux/.config/tmux ~/.config/tmux
ln -s ~/dotfiles/starship/.config/starship.toml ~/.config/starship.toml
ln -s ~/dotfiles/ripgrep/.config/ripgrep ~/.config/ripgrep
ln -s ~/dotfiles/claude/.claude/statusline.sh ~/.claude/statusline.sh
ln -s ~/dotfiles/agents/.agents/skills/grill-me ~/.agents/skills/grill-me
ln -s ~/dotfiles/agents/.agents/skills/grill-me ~/.claude/skills/grill-me
```

## Configs

### nvim

LazyVim-based configuration. On first launch, plugins will auto-install.

### tmux

- Prefix: `C-q`
- Plugins: tpm, tmux-sensible, tmux-yank, vim-tmux-navigator, easyjump
- Plain-text status theme using Catppuccin Mocha colors, with no Nerd Font or
  powerline glyph dependency

Key bindings, beyond the tmux defaults:
- `prefix + Space` - layout picker (replaces the default `next-layout` cycling;
  the menu lists tmux's own `M-1`..`M-7` bindings for the same layouts)
- `prefix + h/l` - previous/next window
- `prefix + H/L` - swap window left/right
- `prefix + j` - pull a pane in from another window
- `prefix + J` - send this pane to another window
- `prefix + f` - fork this pane's Claude Code session (needs
  `~/.local/bin/tmux-fork-claude`, which this repo does not ship)
- `prefix + r` - reload config
- `prefix + s` - easyjump

`tmux.conf` is the reference; this list is a summary and drifts.

### starship

Custom prompt with Nerd Font icons. Add to your shell rc file:

```bash
# ~/.zshrc or ~/.bashrc
eval "$(starship init zsh)"  # or bash
```

### ripgrep

Global search excludes, shared by everything that shells out to `rg` -- the
command line, fzf-lua, anything else. ripgrep looks for no config file on its
own, so the symlink alone does nothing; the shell has to point at it:

```bash
# ~/.zshrc or ~/.bashrc
export RIPGREP_CONFIG_PATH="$HOME/.config/ripgrep/rgrc"
```

Already-running processes keep the environment they started with, so restart
nvim (or the shell) after adding it.

### aerospace

Tiling window manager config (`~/.config/aerospace/aerospace.toml`). Applies
only to a macOS machine with a GUI -- not the headless mini, not wsl. Install
conditions and the stow command are under Installation and in AGENTS.md.

### Agent skills

`grill-me` is one skill used by both Claude Code and Codex. Its only real
directory is `agents/.agents/skills/grill-me`, which Stow puts in the
[user-skill location Codex scans](https://developers.openai.com/codex/build-skills).
The Claude package contains a relative link to that directory, so Stow exposes
the same skill at both `~/.agents/skills/grill-me` and
`~/.claude/skills/grill-me`. There is no copied prompt or harness adapter to
drift.

### Claude

The Claude Code status line, rendering `model · effort · context · 5h remaining
and reset · 7d remaining and reset`:

```
opus · xhigh · 24% ctx · 98% 3h · 58% 3d
```

Only the script is shared. `settings.json` is deliberately not tracked: the two
machines disagree there for real reasons -- the Air carries tmux pane hooks that
publish the session id, the mini carries agent-team env and notification prefs
-- and collapsing them into one file means one machine always loses.

So the symlink alone does nothing, the same way ripgrep's does. Each machine's
own `~/.claude/settings.json` has to point at it:

```json
"statusLine": { "type": "command", "command": "bash ~/.claude/statusline.sh" }
```

Stow folds into `~/.claude` instead of replacing it -- the directory already
exists and is full of machine-local state (credentials, `history.jsonl`,
`projects/`, `sessions/`), so stow descends and links the one leaf file. Stowing
and unstowing leave that state untouched.

The status line is fed a JSON payload on stdin whose shape is a Claude Code
implementation detail, not a documented contract. The script treats every field
as optional and drops a section rather than failing when one goes missing, which
is what keeps a version skew between the two machines from turning into a broken
status bar.
