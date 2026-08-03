# Dotfiles

Portable configuration files for nvim, tmux, starship, and ripgrep.

Configuration management here is GNU Stow plus a `Brewfile` -- symlinks and a
declared tool list, with drift between the two machines reported by
`~/.local/bin/devtools-sync-check`. [NIX.md](NIX.md) records why that is not
nix-darwin, what a migration would look like, and what would change the answer.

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

## Installation

### Using GNU Stow (Recommended)

```bash
brew install stow
cd ~/dotfiles
stow -t ~ nvim tmux starship ripgrep
```

`-t ~` matters when the repo is not a direct child of `$HOME` (the mini keeps it
at `~/code/dotfiles`); stow otherwise targets the repo's parent directory.

### Manual Symlinks

```bash
ln -s ~/dotfiles/nvim/.config/nvim ~/.config/nvim
ln -s ~/dotfiles/tmux/.config/tmux ~/.config/tmux
ln -s ~/dotfiles/starship/.config/starship.toml ~/.config/starship.toml
ln -s ~/dotfiles/ripgrep/.config/ripgrep ~/.config/ripgrep
```

## Configs

### nvim

LazyVim-based configuration. On first launch, plugins will auto-install.

### tmux

- Prefix: `C-q`
- Plugins: tpm, tmux-sensible, tmux-yank, vim-tmux-navigator, rose-pine theme, easyjump

Key bindings:
- `prefix + h/l` - previous/next window
- `prefix + H/L` - swap window left/right
- `prefix + r` - reload config
- `prefix + s` - easyjump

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
