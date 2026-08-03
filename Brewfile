# The tool contract for these dotfiles, made executable:
#
#   brew bundle check --verbose   # name what is missing, change nothing
#   brew bundle install           # put it there
#
# Scoped on purpose to what the configs in this repo need, not to an inventory
# of either machine -- a list that reports syncthing missing on the laptop is a
# list nobody reads twice. Minimum versions live in comments because a Brewfile
# cannot express them; `brew bundle` checks presence and nothing else.
#
# Two real requirements are deliberately absent, both because declaring them
# would report a working machine as broken:
#
#   git 2.48+   mini has no formula -- it uses Apple's /usr/bin/git 2.50.1,
#               which is newer than the bottle air installed. There is no way
#               to say "from either source" here.
#   a Nerd Font mini has the font-jetbrains-mono-nerd-font cask; air has
#               JetBrains Mono NL and Fira Code dropped straight into
#               ~/Library/Fonts. Both render the icons. See README.

# Editor -- 0.11+
brew "neovim"
# Multiplexer -- 3.4+
brew "tmux"
# Prompt -- 1.14+
brew "starship"

# Search and fuzzy finding, for fzf-lua inside the nvim config.
#
# ripgrep is the one that fails quietly rather than loudly: fzf-lua checks
# executable("rg") and silently falls back to `grep --recursive` when it is
# absent. That fallback honours no ignore rules at all, so search keeps
# "working" while burying every real hit under node_modules and vendored
# clones. It went unnoticed on mini for exactly that reason. The shared
# excludes it reads live in ripgrep/.config/ripgrep/rgrc.
brew "ripgrep"  # 14.1+
brew "fd"       # 10.1+
brew "fzf"      # 0.60+

# LSP servers and providers for LazyVim. Both machines also run their own
# version managers -- nvm on mini, pyenv on air -- which shadow these on PATH,
# but the formulae are still what a fresh machine needs to come up.
brew "node"     # 23+
brew "python"   # 3.13+

# Creates the symlinks, per the README's install step.
brew "stow"
