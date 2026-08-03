# Dotfiles

Portable configuration files for nvim, tmux, starship, and ripgrep.

## Prerequisites

### Required Tools

| Tool | Min Version | Install (macOS) |
|------|-------------|-----------------|
| git | 2.48+ | `brew install git` |
| nvim | 0.11+ | `brew install neovim` |
| tmux | 3.4+ | `brew install tmux` |
| starship | 1.14+ | `brew install starship` |

### Recommended Tools

These are used by the nvim config (LazyVim) for searching and fuzzy finding.
Install ripgrep in particular: without it fzf-lua falls back to `grep
--recursive`, which honours no ignore rules at all, so every search drowns in
`node_modules` and vendored clones. The fallback is silent -- searching still
works, it just returns garbage.

| Tool | Min Version | Install (macOS) |
|------|-------------|-----------------|
| ripgrep | 14.1+ | `brew install ripgrep` |
| fd | 10.1+ | `brew install fd` |
| fzf | 0.60+ | `brew install fzf` |
| node | 23+ | `brew install node` |
| python | 3.13+ | `brew install python` |

### Fonts

A [Nerd Font](https://www.nerdfonts.com/) is required for icons in starship and nvim.

```bash
brew install --cask font-jetbrains-mono-nerd-font
```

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
