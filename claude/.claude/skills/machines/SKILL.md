---
name: machines
description: Orient across Mike's three-machine setup — the mini owns repos, git and servers; the Air owns the screen, clipboard, Desktop, Downloads and browser; wsl is a Linux box inside the Windows machine. Each is reachable from the others only over ssh, and your file tools see only the machine you are on. Read BEFORE acting whenever a request mentions the air, the mini, wsl, strongboy, windows, my laptop, my screen, my clipboard, the desktop, downloads, a screenshot, the browser, "the other machine", or names a /Users/mike/..., /Users/nunu/... or /home/mxu/... path. ALSO read before editing any config under ~/.config or ~/.claude (tmux, nvim, starship, ripgrep, statusline, skills) from any working directory: those paths are symlinks into a shared dotfiles repo, so the edit dirties git and reaches only one machine until pushed and pulled.
---

# Which machine am I on?

**Ask, never assume — this file is byte-identical on all three machines.**

```bash
whoami        # nunu → mini    |    mike → air    |    mxu → wsl
```

`$HOME` says the same thing (`/Users/nunu`, `/Users/mike`, `/home/mxu`). For the
tailnet name — the one the machines are actually addressed by — use the resolver
the tmux status line already uses, stowed on all three:

```bash
~/.config/tmux/scripts/host-label.sh        # prints exactly `mini`, `air` or `wsl`
```

It prefers the Tailscale MagicDNS name and falls back to `hostname -s`. Reach for
it rather than `hostname`, because the local short names are `nunus-house`,
`air-2` and `strongboy` and tell you nothing — `strongboy` worst of all, since it
is the name of the *Windows* host and the Windows side is a different tailnet node
(see below).

Sessions usually run on the mini. Not always — which is the whole reason for the
question.

# The split

Ghostty (Air) → Tailscale SSH → tmux (mini) → a Claude Code session. Mike sits at
the Air.

|                 | **mini**                             | **air**                                                       | **wsl**                                                            |
| --------------- | ------------------------------------ | ------------------------------------------------------------- | ------------------------------------------------------------------ |
| user / home     | `nunu` / `/Users/nunu`               | `mike` / `/Users/mike`                                         | `mxu` / `/home/mxu`                                                 |
| what it is      | macOS, headless, always on           | macOS laptop, the one with a human at it                       | WSL2 Ubuntu 20.04 inside the Windows box `strongboy`                |
| tailnet         | `mini`, `100.108.47.86`              | `air`, `100.113.153.88`                                        | `wsl`, `100.67.35.60`                                               |
| local host      | `nunus-house.local`                  | `air-2.local`                                                  | `strongboy` (the Windows host's name)                               |
| owns            | cwd, git, repos, servers, background tasks | the screen, GUI apps, browser, clipboard, Desktop, Downloads, screenshots | a Linux dev environment on the Windows box, plus `/mnt/c` |

Who can reach whom — **not** a full mesh:

| from → to    | how                                                                 |
| ------------ | -------------------------------------------------------------------- |
| air → mini   | `ssh mini`, key `~/.ssh/ibex_mini`                                    |
| mini → air   | `ssh air`, key `~/.ssh/air_ed25519`                                   |
| mini → wsl   | `ssh wsl`, key `~/.ssh/wsl_ed25519`                                   |
| wsl → mini   | `ssh mini` — Tailscale SSH, no key involved                           |
| wsl → air    | **not configured.** Hop: `ssh mini 'ssh air "…"'`                     |
| air → wsl    | **not configured.** Hop through the mini the same way.                |

The mini is the hub. Anything between the Air and wsl goes through it.

**What Moros relies on about these machines binds elsewhere.** This skill orients;
it binds nothing. Which machine Moros's lifecycle tooling recognises, which
release units each runs, what starts at login and how the Air watches the mini
are the Contract of the spec module `spec:platform.machines`, in the moros repo
at `platform/MACHINES.md` (`~/code/moros` on the mini). When a fact here and
that Contract disagree, the Contract is what Moros keeps true; fix this file.

## `strongboy` is two tailnet nodes, not one

One physical Windows machine, two independent Tailscale daemons:

| node        | addr             | what it is                                    |
| ----------- | ---------------- | ---------------------------------------------- |
| `strongboy` | `100.79.243.84`  | the Windows side — native Tailscale            |
| `wsl`       | `100.67.35.60`   | the Linux side — tailscaled running inside WSL2 |

`ssh wsl` lands in Linux. `strongboy` has no sshd at all (the Windows OpenSSH
Server feature is not installed), so it cannot be ssh'd into. This arrangement
exists because WSL2 sits behind a NAT with an IP that changes on every boot, and
every alternative — `netsh portproxy`, mirrored networking — needs an elevated
Windows shell, i.e. a UAC prompt on a screen Mike is not sitting at.

From inside wsl the Windows side is reachable as a **filesystem and as
executables**, which is the one thing no other pair of these machines can do:

```bash
ls /mnt/c/Users/mxu11/Downloads          # the Windows user's files
powershell.exe -NoProfile -Command "..." # runs on Windows, output comes back
"/mnt/c/Program Files/Tailscale/tailscale.exe" status
```

That shell is **not elevated**, and cannot become elevated without someone
clicking UAC on strongboy's monitor. The Windows account `mxu11` *is* an
administrator, so it is possible — just not from here.

# Shared config: one repo, three checkouts

The machines are not independently configured. nvim, tmux, starship, ripgrep, the
Claude Code status line **and these skills** are one repo
(`git@github.com:mi-xu/dotfiles.git`) stowed into all three homes, so every live
config path under `~` is a symlink into a worktree — **editing a config on any
machine edits git.**

|      | checkout          |
| ---- | ----------------- |
| mini | `~/code/dotfiles` |
| air  | `~/dotfiles`      |
| wsl  | `~/code/dotfiles` |

mini and wsl happen to share a path but not a home, so `/Users/nunu/code/dotfiles`
and `/home/mxu/code/dotfiles` are different checkouts of the same repo. Never
hardcode either. `git -C "$(readlink -f ~/.config/tmux)" rev-parse --show-toplevel`
resolves it from any of the three. A change reaches the others only via commit →
push → pull, then a reload (`tmux source-file`, restart nvim, restart the shell;
skills are re-read per session).

Read that repo's `AGENTS.md` before editing anything under `~/.config` or
`~/.claude`: nvim/tmux/ripgrep are linked at the *directory* level, so `ls -l` on a
file inside them shows a regular file and hides the link entirely.

Not in the repo, and per-machine on purpose: `~/.zshrc`,
`~/.claude/settings.json`, Ghostty's config (Air only), and everything WSL-specific
under `/etc` (see the wsl gotchas).

# Which machine does an ambiguous request mean?

Anything with a **human body attached** — he sees it, clicks it, copies it, drags
it — is the **Air**: "my screen", "my clipboard", the Desktop, Downloads, a
screenshot, "that PDF I just downloaded", "the tab I have open".

Anything **code- or tool-shaped** is the **mini**: the repo, cwd, "this file", git,
a dev server, a background job.

**wsl is never the default.** It is meant only when the request names it, names
`strongboy` or Windows, or the session is already running there — in which case
"this repo" and "this file" are local and mean wsl, not the mini.

That mapping is about where the *thing* lives, not where you are running. If you
are on the Air, the screen recipes below are local and the `ssh air` wrapper comes
off; from wsl they need a mini hop.

# Recipes

`$SP` below = this session's scratchpad directory. Written from the mini, the
common case. **From the Air, drop the `ssh air` wrapper** — those paths are local
there. To go the other way, swap in `ssh mini` or `ssh wsl`. **From wsl, wrap the
Air ones**: `ssh mini 'ssh air "…"'`.

## Look at the latest screenshot on the Air

```bash
ssh air 'cat "$(ls -t ~/Desktop/Screenshot*.png | head -1)"' > "$SP/shot.png"
```

then `Read $SP/shot.png`. For the Nth-newest, swap `head -1` for `sed -n '2p'`.

Why this shape: **the filename never leaves the remote shell.** macOS names
screenshots `Screenshot 2026-08-02 at 6.23.48<U+202F>PM.png` — a regular space *and*
a narrow no-break space. Interpolating that into a local command, or matching it
with `\s`, fails in ways that look like the file is missing. Command substitution
on the far side sidesteps the whole problem.

Screenshots land in `~/Desktop` as PNG (macOS defaults, confirmed unchanged on the
Air).

## Any file on another machine

```bash
ssh air 'cat ~/Downloads/whatever.pdf' > "$SP/whatever.pdf"   # then Read it
ssh air 'ls -lt ~/Desktop | head'                              # browse
scp local.txt air:'~/Desktop/'                                 # push
scp local.txt wsl:'~/'                                         # same, to wsl (from the mini)
```

## The Air's clipboard — the one Mike means

```bash
ssh air pbpaste
printf '%s' "$text" | ssh air pbcopy
ssh air 'osascript -e "return (clipboard info)"'    # what flavors are on it
```

Run from the mini, plain `pbpaste` reads the **mini's** pasteboard, which holds
nothing Mike has copied. On wsl there is no `pbpaste` at all; Windows has
`clip.exe` and `powershell.exe Get-Clipboard`, but that is strongboy's clipboard,
which Mike is also not looking at.

Cmd+Ctrl+Shift+4 puts a screenshot on the clipboard with no file anywhere. When
`clipboard info` shows a `PNGf` flavor:

```bash
ssh air 'osascript -e "set f to open for access POSIX file \"/tmp/clip.png\" with write permission" -e "write (the clipboard as «class PNGf») to f" -e "close access f"'
ssh air 'cat /tmp/clip.png' > "$SP/clip.png"
```

## Run something on another machine

```bash
ssh air 'git -C ~/notes status'
ssh wsl 'ls ~/code'
```

Non-interactive ssh gets a stripped `PATH`, **in every direction**:

```
air:   /Users/mike/.cargo/bin:/usr/bin:/bin:/usr/sbin:/sbin
mini:  /usr/bin:/bin:/usr/sbin:/sbin
wsl:   /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games:/usr/local/games:/snap/bin
```

No Homebrew on the macOS pair. `rg`, `node`, `fd`, `stow` and ~560 other brew
tools are installed but invisible, so `command -v` reports them missing when they
are not. Reach them with a login shell:

```bash
ssh air 'zsh -lc "rg pattern ~/notes"'
ssh wsl 'bash -lc "rg pattern ~/code"'
```

On wsl a login shell finds `rg` (`~/.local/bin`) and `git`, but **not** `node` or
`pnpm` — those load from a version manager that only runs in an interactive
shell. Assume nothing there; check.

# Gotchas

- A `/Users/mike/...` path is remote from the mini and local on the Air;
  `/Users/nunu/...` is the reverse; `/home/mxu/...` is local only on wsl. Glob/Grep
  will not find the remote one.
- Paths dragged from Finder into Ghostty arrive with the U+202F unescaped —
  they're Air paths *and* syntactically broken.
- `open`, a GUI app, or a browser launched on the mini appears on no screen Mike
  can see. To put something in front of him: `ssh air open <url-or-file>`. From
  wsl: `ssh mini 'ssh air open <url>'`. A browser launched inside WSL is equally
  invisible.
- Servers started on the mini are reachable from the Air over Tailscale at `mini` /
  `100.108.47.86`, and publicly at `https://mini.taileaf610.ts.net` (Funnel is on).
  A server started inside wsl binds a NAT'd interface: reachable over the tailnet
  at `wsl` / `100.67.35.60`, but **not** at `strongboy`.
- Tailnet `taileaf610.ts.net` also has `iphone-13`, `iphone193` and `strongboy`
  (Windows). Only `mini`, `air` and `wsl` have an `ssh` config alias.

## wsl-specific

- **No systemd.** `systemctl` does nothing. `tailscaled` and `sshd` are started by
  `/usr/local/bin/wsl-boot.sh`, which `/etc/wsl.conf` runs as root at every WSL
  start. A service that "should be running" and isn't is almost always this:
  check `pgrep -x tailscaled` and `service ssh status`, then rerun that script.
- Nothing under `/etc` here is in the dotfiles repo — `wsl.conf`, `wsl-boot.sh`
  and the sshd config are machine-local and unbacked-up. Re-creating this box means
  re-creating them by hand.
- `sudo` prompts for a password, so an agent cannot use it unattended. Write a
  script and have Mike run it with `! sudo bash <path>`.
- The WSL IP (`172.x`) changes on every boot. Never write it down; use the tailnet
  name.
- `--netfilter-mode=off` is deliberate: the WSL kernel has no `connmark` iptables
  module, and tailscaled logs a health warning without it. This node is not a
  subnet router or exit node, so it needs no netfilter rules.
- `openssh-server` ships with no host keys generated on a distro that never ran an
  init system; `sshd` then exits silently at startup. `ssh-keygen -A` is the fix.

---

Every command above was run end-to-end on 2026-08-02 except two, which are marked
in place: `ssh air open` and the `«class PNGf»` clipboard coercion (its
file-writing half *was* verified with a text clipboard).

Re-verified and extended on 2026-08-05: both macOS checkout paths, the
`readlink -f` resolve, `ssh mini` in the air→mini direction, both non-interactive
PATHs, `host-label.sh` returning `mini`/`air`, and a full commit → push → pull
round trip.

wsl added 2026-09-19, and everything in its rows verified from it: the node
joining the tailnet, `ssh wsl` inbound from the mini, `ssh mini` outbound,
`ssh air` failing outbound (publickey) and succeeding through the mini hop, the
stripped inbound PATH, `/mnt/c` and `powershell.exe`, the non-elevated Windows
shell, and `host-label.sh` printing `wsl`, `mini` and `air` on the three machines
after the portability fix in the same commit.
