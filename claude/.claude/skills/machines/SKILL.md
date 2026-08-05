---
name: machines
description: Orient across Mike's two-machine setup — the mini owns repos, git and servers; the Air owns the screen, clipboard, Desktop, Downloads and browser. Each is reachable from the other only over ssh, and your file tools see only the machine you are on. Read BEFORE acting whenever a request mentions the air, the mini, my laptop, my screen, my clipboard, the desktop, downloads, a screenshot, the browser, "the other machine", or names a /Users/mike/... or /Users/nunu/... path. ALSO read before editing any config under ~/.config or ~/.claude (tmux, nvim, starship, ripgrep, statusline, skills) from any working directory: those paths are symlinks into a shared dotfiles repo, so the edit dirties git and reaches only one machine until pushed and pulled.
---

# Which machine am I on?

**Ask, never assume — this file is byte-identical on both machines.**

```bash
whoami        # nunu → you are on the mini    |    mike → you are on the Air
```

`$HOME` says the same thing (`/Users/nunu` vs `/Users/mike`). For the tailnet name — the one both machines are actually addressed by — use the resolver the tmux status line already uses, stowed on both:

```bash
~/.config/tmux/scripts/host-label.sh        # prints exactly `mini` or `air`
```

It prefers the Tailscale MagicDNS name and falls back to `hostname -s`. Reach for it rather than `hostname`, because the local short names are `nunus-house` and `air-2` and tell you nothing.

Sessions usually run on the mini. Not always — which is the whole reason for the question.

# The split

Ghostty (Air) → Tailscale SSH → tmux (mini) → a Claude Code session. Mike sits at the Air.

|              | **mini**                                                       | **air**                                                                   |
| ------------ | -------------------------------------------------------------- | ------------------------------------------------------------------------- |
| user / home  | `nunu` / `/Users/nunu`                                          | `mike` / `/Users/mike`                                                    |
| host         | `nunus-house.local`, `100.108.47.86`                            | `air-2.local`, `100.113.153.88`                                           |
| owns         | cwd, git, repos, servers, background tasks                      | the screen, GUI apps, browser, clipboard, Desktop, Downloads, screenshots  |
| reach it     | `ssh mini` — from the Air, key `~/.ssh/ibex_mini`               | `ssh air` — from the mini, key `~/.ssh/air_ed25519`                        |

Both directions are configured and passwordless, ~1s each way.

**Your file tools only see the machine you are on.** There is no way to Read a path on the other one; it has to be copied over first.

# Shared config: one repo, two checkouts

The machines are not independently configured. nvim, tmux, starship, ripgrep, the Claude Code status line **and these skills** are one repo (`git@github.com:mi-xu/dotfiles.git`) stowed into both homes, so every live config path under `~` is a symlink into a worktree — **editing a config on either machine edits git.**

|      | checkout          |
| ---- | ----------------- |
| mini | `~/code/dotfiles` |
| air  | `~/dotfiles`      |

Different paths; never hardcode one. `git -C "$(readlink -f ~/.config/tmux)" rev-parse --show-toplevel` resolves it from either side. A change reaches the other machine only via commit → push → pull, then a reload (`tmux source-file`, restart nvim, restart the shell; skills are re-read per session).

Read that repo's `AGENTS.md` before editing anything under `~/.config` or `~/.claude`: nvim/tmux/ripgrep are linked at the *directory* level, so `ls -l` on a file inside them shows a regular file and hides the link entirely.

Not in the repo, and per-machine on purpose: `~/.zshrc`, `~/.claude/settings.json`, Ghostty's config (Air only).

# Which machine does an ambiguous request mean?

Anything with a **human body attached** — he sees it, clicks it, copies it, drags it — is the **Air**: "my screen", "my clipboard", the Desktop, Downloads, a screenshot, "that PDF I just downloaded", "the tab I have open".

Anything **code- or tool-shaped** is the **mini**: the repo, cwd, "this file", git, a dev server, a background job.

That mapping is about where the *thing* lives, not where you are running. If you are on the Air, the screen recipes below are local and the `ssh air` wrapper comes off; if you are on the mini, they need it.

Take the default, state the assumption in a clause ("grabbing it from the Air's Desktop —"), keep going. Only ask when the two readings lead somewhere genuinely different.

# Recipes

`$SP` below = this session's scratchpad directory. Written from the mini, the common case. **From the Air, drop the `ssh air` wrapper** — those paths are local there. To go the other way, swap in `ssh mini`.

## Look at the latest screenshot on the Air

```bash
ssh air 'cat "$(ls -t ~/Desktop/Screenshot*.png | head -1)"' > "$SP/shot.png"
```

then `Read $SP/shot.png`. For the Nth-newest, swap `head -1` for `sed -n '2p'`.

Why this shape: **the filename never leaves the remote shell.** macOS names screenshots `Screenshot 2026-08-02 at 6.23.48<U+202F>PM.png` — a regular space *and* a narrow no-break space. Interpolating that into a local command, or matching it with `\s`, fails in ways that look like the file is missing. Command substitution on the far side sidesteps the whole problem.

Screenshots land in `~/Desktop` as PNG (macOS defaults, confirmed unchanged on the Air).

## Any file on the other machine

```bash
ssh air 'cat ~/Downloads/whatever.pdf' > "$SP/whatever.pdf"   # then Read it
ssh air 'ls -lt ~/Desktop | head'                              # browse
scp local.txt air:'~/Desktop/'                                 # push
```

## The Air's clipboard — the one Mike means

```bash
ssh air pbpaste
printf '%s' "$text" | ssh air pbcopy
ssh air 'osascript -e "return (clipboard info)"'    # what flavors are on it
```

Run from the mini, plain `pbpaste` reads the **mini's** pasteboard, which holds nothing Mike has copied.

Cmd+Ctrl+Shift+4 puts a screenshot on the clipboard with no file anywhere. When `clipboard info` shows a `PNGf` flavor:

```bash
ssh air 'osascript -e "set f to open for access POSIX file \"/tmp/clip.png\" with write permission" -e "write (the clipboard as «class PNGf») to f" -e "close access f"'
ssh air 'cat /tmp/clip.png' > "$SP/clip.png"
```

## Run something on the other machine

```bash
ssh air 'git -C ~/notes status'
```

Non-interactive ssh gets a stripped `PATH`, **in both directions**:

```
air:   /Users/mike/.cargo/bin:/usr/bin:/bin:/usr/sbin:/sbin
mini:  /usr/bin:/bin:/usr/sbin:/sbin
```

No Homebrew either way. `rg`, `node`, `fd`, `stow` and ~560 other brew tools are installed but invisible, so `command -v` reports them missing when they are not. Reach them with a login shell:

```bash
ssh air 'zsh -lc "rg pattern ~/notes"'
```

# Gotchas

- A `/Users/mike/...` path is remote when you are on the mini and local when you are on the Air; `/Users/nunu/...` is the reverse. Glob/Grep will not find the remote one.
- Paths dragged from Finder into Ghostty arrive with the U+202F unescaped — they're Air paths *and* syntactically broken.
- `open`, a GUI app, or a browser launched on the mini appears on no screen Mike can see. To put something in front of him: `ssh air open <url-or-file>`.
- Servers started on the mini are reachable from the Air over Tailscale at `mini` / `100.108.47.86`, and publicly at `https://mini.taileaf610.ts.net` (Funnel is on).
- Tailnet `taileaf610.ts.net` also has `iphone-13` and `strongboy` (Windows). No `ssh` config alias for those.

---

Every command above was run end-to-end on 2026-08-02 except two, which are marked in place: `ssh air open` and the `«class PNGf»` clipboard coercion (its file-writing half *was* verified with a text clipboard).

Re-verified and extended on 2026-08-05: both checkout paths, the `readlink -f` resolve on both machines, `ssh mini` in the air→mini direction, both non-interactive PATHs, `host-label.sh` returning `mini`/`air` on the respective machines, and a full commit → push → pull round trip.
