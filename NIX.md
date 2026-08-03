# Nix, and why not yet

**Status: considered on 2026-08-03, deferred.** Not rejected -- the reasoning
below is about sequencing, and the conditions that would change the answer are
listed at the end.

This was written while fixing a search bug: ripgrep was absent from mini, and
fzf-lua responded by falling back to `grep --recursive` without saying so, which
honours no ignore rules at all. Nothing in this repo could have caught that,
which is a fair description of the gap Nix fills.

## What it is

Nix builds every package from a derivation and installs it to
`/nix/store/<hash>-ripgrep-15.2.0`, where the hash covers every input: source,
compiler, flags, and the entire transitive dependency graph. Two consequences
follow that Homebrew structurally cannot offer. Versions coexist without
conflict, because nothing shares a prefix. And installing is building a new
store path and flipping a symlink, never mutating an existing one.

**nix-darwin** is the macOS system layer above that: an expression describing
packages, launchd agents, macOS defaults, shells and which Homebrew casks should
exist, realised by `darwin-rebuild switch`. **home-manager** is the same idea
scoped to a home directory -- dotfiles and per-user program config.

Each switch creates a numbered *generation* and flips a symlink atomically, so
`darwin-rebuild --rollback` returns to the previous one. Nothing was edited in
place, so there is nothing to un-edit. Compare `brew upgrade ripgrep`, which
deletes the old version on the way to the new one.

## What it would actually fix here

As of this writing the repo covers most of what matters already: stow puts the
configs in place, `Brewfile` declares the tools, and `~/.local/bin/devtools-sync-check`
reports version drift between the machines. Two gaps survive that, and they are
the honest case for Nix.

**Per-machine `.zshrc` is untracked.** It has to be: mini is `/Users/nunu` and
air is `/Users/mike`, and stow is a symlink farm with no templating and no
notion of a variable. So `RIPGREP_CONFIG_PATH` was added by hand to both files
on the same afternoon, and the next such export will be too. home-manager
expresses that once, with `config.home.homeDirectory` standing in for the
difference.

**Homebrew has no lockfile.** `Brewfile` declares *which* tools, never *which
version* -- each machine independently resolves whatever the tap says on the day
it runs. That is the entire reason `devtools-sync-check` exists. A `flake.lock`
pins the nixpkgs revision, so both machines don't merely land on 15.2.0, they
land on the same store hash. Drift stops being something to detect and becomes
something that cannot arise. What remains is one question -- has each machine
been rebuilt to the current lock -- which is a `git rev-parse` comparison rather
than a version probe per tool.

## What it would not fix

GUI applications stay Homebrew's job. nix-darwin's `homebrew.casks` declares
them and shells out to `brew bundle`, which is an improvement over remembering,
but it is a layer over brew rather than a replacement. Ghostty, Anki and the
Nerd Font casks stay where they are.

It also does not settle the two things the `Brewfile` deliberately leaves out.
Apple's `/usr/bin/git` on mini is still outside any declaration, and fonts
installed as loose `.ttf` files in `~/Library/Fonts` on air stay that way unless
they move into home-manager.

## Migration sketch

Phased so that each step is independently useful and independently abandonable.
Nothing here requires deleting the stow layout or the Brewfile first -- they stay
valid throughout, which is what makes retreat cheap.

**0. Install Nix on mini only.** Declare nothing. `nix run nixpkgs#hello`, look
at the store, get a feel for it. mini is the right machine to experiment on
because air is where we actually sit.

**1. Packages only, mini only.** A flake with `darwinConfigurations.mini` whose
`environment.systemPackages` is the Brewfile's nine formulae. Homebrew stays
installed; the two coexist and PATH order decides which wins. The point of this
phase is the `darwin-rebuild switch` loop and generations, not coverage. Retreat
is uninstalling Nix.

**2. Add air, share a module.** `darwinConfigurations.air` importing the same
shared module, with the username as a module argument -- `nunu` and `mike` differ
from the first line, so the split has to exist before it is convenient. From
here `flake.lock` pins both machines to one nixpkgs. Keep `devtools-sync-check`
running; it still covers everything brew owns.

**3. home-manager, smallest config first.** ripgrep's `rgrc` is the right
opener: one file, no templating, no runtime writes.

```nix
# shared.nix -- imported by darwinConfigurations.mini and .air
{ pkgs, config, ... }: {
  environment.systemPackages = with pkgs; [
    neovim tmux starship ripgrep fd fzf stow
  ];

  home-manager.users.${config.myUser} = { config, ... }: {
    home.file.".config/ripgrep/rgrc".text = ''
      --glob=!/repos/
    '';
    programs.zsh.sessionVariables.RIPGREP_CONFIG_PATH =
      "${config.home.homeDirectory}/.config/ripgrep/rgrc";
  };
}
```

Then starship, then tmux. **Leave nvim until last, and expect a fight.**
lazy.nvim writes a lockfile and plugin state next to a config that home-manager
wants to own as a read-only store path. The usual resolution is
`config.lib.file.mkOutOfStoreSymlink`, which links to a mutable checkout instead
of copying into the store -- effectively what stow already does. Which is worth
sitting with: for nvim specifically, the current arrangement may just be right.

**4. The `.zshrc`.** The actual prize, and the reason to do any of this. Both
files become one `programs.zsh` declaration with the per-host differences as
module arguments.

**5. launchd and casks.** `launchd.user.agents.devtools-sync-check` replaces the
plist that is currently copied to both machines by hand, and `homebrew.casks`
declares ghostty, anki and the fonts. At this point re-evaluate
`devtools-sync-check` itself: for anything the flake owns it is dead weight, and
what remains is a narrower check over brew-owned things -- or nothing.

## Costs, stated plainly

The Nix language is lazy, functional and genuinely strange for the first week,
and its error messages are the most-complained-about thing in the ecosystem,
deservedly. macOS upgrades occasionally break the `/nix` volume or the build
users; better than it was, still real. The store grows without bound until
`nix-collect-garbage -d`. Budget a weekend to get something running and rather
longer to feel fluent.

Set against that: the remaining gap is two items, both currently survivable.
That ratio is the whole argument for waiting.

## What would change the answer

- **A third machine, or rebuilding one from scratch.** Reproducibility stops
  being theoretical the moment a machine has to be recreated rather than
  maintained.
- **The untracked `.zshrc` causing a real bug** rather than a hand-copy. So far
  it has cost minutes; the day it costs a debugging session, the calculus moves.
- **Needing a version brew does not carry, or two versions at once.** This is
  the thing Homebrew cannot do at any price.
- **`devtools-sync-check` growing a third or fourth special case.** Each one is
  evidence of building a worse version of something that already exists.

## Reading

- nix-darwin: <https://github.com/nix-darwin/nix-darwin>
- home-manager: <https://nix-community.github.io/home-manager/>
- *Nix Pills* for the model underneath: <https://nixos.org/guides/nix-pills/>

Bootstrap invocations have churned across releases -- take the exact commands
from the current nix-darwin README rather than from here.
