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

## Three checkouts, three paths

|      | checkout          | user   | shell  |
| ---- | ----------------- | ------ | ------ |
| mini | `~/code/dotfiles` | `nunu` | zsh    |
| Air  | `~/dotfiles`      | `mike` | zsh    |
| wsl  | `~/code/dotfiles` | `mxu`  | bash   |

Same repo (`git@github.com:mi-xu/dotfiles.git`), different absolute paths. Never
hardcode one. `git -C ~/code/dotfiles ...` fails on the Air, and the failure
reads as "the Air isn't using this repo" — which is false, and has been
concluded here before.

mini and wsl share the *string* `~/code/dotfiles` but not the home it expands
in, so `/Users/nunu/code/dotfiles` and `/home/mxu/code/dotfiles` are two
different checkouts. A path that looks familiar is not evidence you are on the
machine you think you are; `whoami` is.

Resolve it rather than guessing. This works from any linked path, on any of the
three, for both link granularities below:

```bash
git -C "$(readlink -f ~/.config/tmux)" rev-parse --show-toplevel
```

## The `ls -l` trap

Some packages link a whole **directory**; others fold individual links into
existing state directories:

| package  | link                                                            | granularity |
| -------- | --------------------------------------------------------------- | ----------- |
| nvim     | `~/.config/nvim` → `<repo>/nvim/.config/nvim`                    | directory   |
| tmux     | `~/.config/tmux` → `<repo>/tmux/.config/tmux`                    | directory   |
| ripgrep  | `~/.config/ripgrep` → `<repo>/ripgrep/.config/ripgrep`           | directory   |
| starship | `~/.config/starship.toml` → `<repo>/starship/.config/…`          | file        |
| agents   | `~/.agents/skills/grill-me` → `<repo>/agents/…/grill-me`       | directory   |
| claude   | `~/.claude/statusline.sh` → `<repo>/claude/.claude/statusline.sh`| file        |
| claude   | `~/.claude/skills/<name>` → `<repo>/claude/.claude/skills/<name>`| directory   |
| aerospace| `~/.config/aerospace/aerospace.toml` → `<repo>/aerospace/.config/…` | file     |

`claude` is the one mixed package: `statusline.sh` is a leaf link, and each
skill under `~/.claude/skills/` is its own directory link. `grill-me` is not
copied between harnesses: its real directory is under the neutral `agents`
package, where Codex discovers user skills, and
`claude/.claude/skills/grill-me` is a relative link back to it. Both harness
paths therefore resolve to the same tracked `SKILL.md`. Editing it through
either path propagates with no re-stow — but **adding a whole new shared skill
needs entries in both packages and `stow -t ~ agents claude`** on each machine,
or it stays invisible on that harness.

For the directory ones, `ls -l ~/.config/tmux/tmux.conf` reports **a regular
file**. The symlink is one level up and the listing hides it entirely. That
looks like "this file is not tracked", which is wrong, and is the specific
mistake this document exists to stop. Use `ls -ld` on the *directory*, or
`readlink -f` on the file.

Granularity has a second consequence. A **new** file added to `nvim/`, `tmux/`
or `ripgrep/` shows up on the machine immediately, because the whole directory
is a single link. A new leaf added to `starship/`, `agents/` or `claude/` does
**not** — it takes a re-stow of the corresponding package to create the new
link. Stow folds rather than replaces, so `~/.agents`, `~/.claude` and
`~/.config` stay real directories full of machine-local state, and stowing or
unstowing leaves that state alone.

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

Tracked: nvim, tmux, starship, ripgrep, aerospace (macOS GUI machines only,
see "Optional packages"), the Claude Code status line script,
user-scoped skills shared between Claude Code and Codex where compatible, the
Brewfile, `.wezterm.lua`.

Harness-neutral skill sources live at `agents/.agents/skills/`; Claude-only
skills remain under `claude/.claude/skills/`. `grill-me` is exposed to Claude
through a relative link, without a second copy. The skills were hand-maintained
per-machine until 2026-08-05 and had already drifted -- `grill-me` existed in
two different versions, `machines` only on the mini, `imagine` only on the Air.
Treat a skill that exists on one machine only as a bug now, not a preference.

Untracked, but depended on:

- `~/.local/bin/tmux-fork-claude` — called by `tmux.conf` at `prefix f`. Present
  on mini and Air, **absent on wsl**; if it goes missing the binding fails
  quietly.
- `~/.local/bin/devtools-sync-check` — the drift reporter README points at.
  Present on mini and Air, **absent on wsl**.
- `~/.claude/settings.json` — deliberately divergent per machine; README says
  why. It is also what points Claude Code at the tracked `statusline.sh`.
- `~/.zshrc` — deliberately per-machine. It exports `RIPGREP_CONFIG_PATH`,
  without which the ripgrep symlink does nothing at all. wsl runs bash and has
  no `~/.zshrc`; the same export lives in its `~/.bashrc`.

"It is in the repo" and "it works on this machine" are independent facts. Check
both.

## Optional packages: only stow where the condition holds

Most packages are for every machine. **`aerospace` is not.** It configures
AeroSpace, a tiling window manager for the macOS GUI, so it applies only to a
machine that is (a) macOS and (b) has a screen with windows to tile. Today
that is the **Air only**. The mini is macOS but headless-by-use (reached over
ssh, no GUI session anyone looks at), and wsl is Linux; stowing it there drops
a dead `~/.config/aerospace/` and, on wsl, a config for a program that cannot
exist.

Rules for an agent:

- **Never add `aerospace` to a blanket `stow -t ~ <all packages>`** and do not
  stow it "for parity". A package present on two machines and not the third is
  a bug for core packages (see below); for this one the absence is correct.
  The same reasoning would apply to a future `ghostty` package.
- Test the condition before touching it: `[ "$(uname)" = Darwin ]` **and** a GUI
  session you can reason about (`/Applications/AeroSpace.app` exists). If
  either fails, leave it alone.
- Install on a qualifying machine with `--no-folding`, because
  `~/.config/aerospace/` also holds machine-local `*.bak` files that must not
  end up inside the repo:
  `stow -t ~ --no-folding aerospace`. That links only `aerospace.toml`.
- The config hardcodes `/opt/homebrew/bin/aerospace` (Apple silicon), which is
  one more reason it is not portable.
- Reload with `aerospace reload-config`; a pull alone does not apply it.

## The terminal is not tracked here

`.wezterm.lua` is **vestigial**. It is a tracked file at the repo *root*,
outside every package directory, so `stow -t ~ …` never touches it; the mini
hand-links it with an absolute path (the only absolute link in the setup) to a
WezTerm that is no longer installed there. The terminal in use is Ghostty.

Ghostty's config is not tracked. It exists only on the Air, at
`~/.config/ghostty/`, unlinked and untracked — which is consistent with where
the terminal actually runs: the Air has the screen, the mini is reached over
ssh and has no GUI terminal at all. A `ghostty` stow package would be an
Air-only package, the first one, and that asymmetry is why it has not been
added rather than an oversight.

Neither terminal is in the `Brewfile`.

## wsl is only partly stowed

Added 2026-09-19. `nvim`, `tmux`, `ripgrep`, `starship` and `claude` are linked
there exactly as on the macOS pair, so the status line, the skills and the
editor config are live and tracked. What is *not* true there yet:

- **`agents` is not stowed.** `~/.agents/skills/grill-me` is a real directory
  holding a byte-identical **copy**, not a link into the worktree. Editing
  grill-me through that path on wsl silently edits nothing git can see. Fix with
  `rm -rf ~/.agents/skills/grill-me && stow -t ~ agents` from the checkout.
- **`~/.local/bin/tmux-fork-claude` and `~/.local/bin/devtools-sync-check` are
  absent**, so `prefix f` fails quietly there and the drift reporter does not
  run.
- **No `~/.zshrc`, because the shell is bash.** `RIPGREP_CONFIG_PATH` is
  exported from `~/.bashrc` instead; the same variable, a different file to
  edit.
- Nothing under `/etc` on wsl is tracked here, and it depends on some:
  `/etc/wsl.conf` and `/usr/local/bin/wsl-boot.sh` are what start `tailscaled`
  and `sshd` at WSL boot. They are machine-local and unbacked-up.

Treat a *core* package that exists on two machines and not the third the same
way this file already treats a skill that exists on one: a bug, not a
preference. Optional packages (aerospace) are exempt; see above.

## Propagating a change

```bash
# 1. edit — you are already editing the worktree
# 2. commit from whichever path this machine uses
git -C ~/code/dotfiles commit -am "..."   # mini;  ~/dotfiles on the Air
git -C ~/code/dotfiles push
# 3. pull it through — both of the others
ssh wsl 'git -C ~/code/dotfiles pull --ff-only'    # from the mini; wsl reaches
                                                   # the Air only via a mini hop
```

**The Air cannot be pulled by an agent.** Its GitHub key
(`~/.ssh/gh_ed25519`) is passphrase-protected with `UseKeychain yes`, so it
unlocks only in a session that has both a Keychain and a running ssh-agent. A
non-interactive `ssh air '…'` has neither, and the failure reads
`Permission denied (publickey)` / `make sure you have the correct access
rights`, which looks like a missing deploy key or a deleted repo and is
neither. Worse, plain `ssh air 'git …'` resolves to Apple's `/usr/bin/git`,
which refuses to run at all until the Xcode license is accepted — a different
error for the same root cause, the stripped PATH.

So step 3 for the Air is Mike's to run, in his own shell, on the Air:

```bash
git -C ~/dotfiles pull --ff-only
```

An agent should ask for that rather than report the change propagated. mini and
wsl have passphrase-less keys and pull fine unattended.

Then reload, because a pull rewrites the file but nothing re-reads it:

| config             | reload                                            |
| ------------------ | ------------------------------------------------- |
| tmux               | `tmux source-file ~/.config/tmux/tmux.conf`, or `prefix r` |
| nvim               | restart nvim                                      |
| ripgrep, starship  | restart the shell                                 |
| Claude status line | next render, no action                            |
| Claude/Codex skill | next agent session                                |

Commits here are prose: an imperative subject, then a body saying why, what was
considered instead, and what was deliberately left undone. `git log` is the
reference. Commits go straight to `main`; the history is linear and there are no
branches.

## Working across the ssh boundary

The mechanics of reaching the Air at all — `ssh air`, the clipboard, the
screen, and the stripped non-interactive `PATH` — belong to the user-scoped
`machines` skill (`~/.claude/skills/machines/SKILL.md`). Read that for the
boundary; this file only covers what crosses it.

One consequence is worth restating because it lands directly on this repo:
`ssh air 'command -v stow'` returns nothing, because the non-interactive PATH
has no `/opt/homebrew/bin`. That reads as "the Air has no stow", and it is
false — stow 2.4.0 is installed on both machines. Same for `rg` and every other
brew tool the configs assume. Use `ssh air 'zsh -lc "..."'` when the real
environment matters, or test the path directly with
`[ -x /opt/homebrew/bin/stow ]`.
