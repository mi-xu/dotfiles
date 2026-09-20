# The stamp, and what it survives

`~/.claude/hooks/tmux-pane-stamp.sh` writes the session's identity onto the tmux
pane that owns it. **tmux is the registry**: the stamp dies with the pane, so
there is no stale state to reap and nothing to garbage-collect.

Requires tmux ≥ 3.0 and `jq` (mini and Air: tmux 3.7b; wsl: tmux 3.7c at
`~/.local/bin/tmux`. All three have `/usr/bin/jq` — system jq, so it survives the
stripped PATH a non-interactive hook runs under).

## Why it can be exact

A session knows its own identity, and a hook runs where that identity is visible.
The hook receives JSON on stdin:

```json
{"hook_event_name":"SessionStart","session_id":"fc714223-…","transcript_path":"/Users/nunu/.claude/projects/-Users-nunu-code-moros/fc714223-….jsonl","cwd":"/Users/nunu/code/moros"}
```

and `$TMUX_PANE` in its environment. Those two facts together are the whole
mechanism.

Note that `transcript_path` arrives **in the payload**. Deriving it instead means
reimplementing Claude Code's private slug rule — every `/` *and every `.`*
becomes a `-` — which is a guess about someone else's layout. Take the one you
are given.

The identity is *not* visible from outside the process: a live `claude` holds no
per-session file handle (no transcript fd, no lock, no socket — verified with
`lsof`), and `CLAUDE_CODE_SESSION_ID` is set for the children Claude Code spawns,
never on the claude process itself. Probing from outside and concluding "there is
no link" is the specific mistake this file exists to stop. The link faces inward.

## The three options

```bash
tmux show -p -t %14 -qv @claude_session       # fc714223-437d-4e5f-9011-fdc69e00c3ea
tmux show -p -t %14 -qv @claude_transcript    # …/fc714223-….jsonl
tmux show -p -t %14 -qv @claude_cwd           # /Users/nunu/code/moros
```

Read with `show -p -qv`, not a `#{@claude_session}` format string: older tmux
renders an unset user option as empty in a format, which is indistinguishable
from "not stamped".

`@claude_cwd` is not decoration. **`--resume` is directory-scoped**, so a session
id alone will not reopen a session:

```bash
sid=$(tmux show -p -t %14 -qv @claude_session)
dir=$(tmux show -p -t %14 -qv @claude_cwd)
(cd "$dir" && claude --resume "$sid")
```

`@claude_session` is also read by `prefix f` (`tmux-fork-claude`,
`tmux.conf:136`), which forks the session running in a pane. **Do not rename it.**

## What it survives

| Event | Survives | Why |
| --- | --- | --- |
| Pane moved to another window, `break-pane`, `join-pane` | **yes** | keyed on `%14`. tmux never changes a pane id on move and never reuses one, so the stamp follows the pane, not its position |
| `/clear`, `/compact`, `--resume` | **yes** | `SessionStart` covers startup, resume, clear and compact |
| Pane closed, crash, `kill -9` | **yes, by construction** | the options are destroyed with the pane. Nothing to reap and nothing to mistakenly read |
| Claude exits, pane stays | **yes** | `SessionEnd` clears all three, so a dead pane does not read as live |
| Session started outside tmux | **not stamped** | the `$TMUX` guard makes it a no-op, correctly — there is no pane to stamp |
| Session started before the hook existed | **not stamped, and unreachable** | hooks are snapshotted at session start. `claude agents --json` covers these instead |

## Gotchas, each one paid for

- **stdout is load-bearing.** For `SessionStart` and `UserPromptSubmit`, hook
  stdout is injected into Claude's context. The script prints nothing and every
  tmux call is redirected.
- **Always exit 0.** A non-zero, non-2 exit puts a hook-error notice in the
  transcript on *every prompt*.
- **`UserPromptSubmit` is the re-stamp, and it is not optional.** Hooks have been
  reported to hand back the original session's `session_id` across `/exit` +
  `--continue` (anthropics/claude-code#9188). Treat a `SessionStart`-only stamp
  as provisional; the next prompt corrects it.
- **Print mode does not fire it.** `claude -p "…"` runs the session without
  firing `SessionStart` at all, and `--debug hooks` prints nothing there either.
  Verified 2026-08-05 — do not use `-p` to test a hook. Start an interactive
  session in a scratch window instead; startup alone stamps, with no prompt.
- **A stamped session may still have no transcript.** A session that has started
  but not been prompted has written no file. It is *identified but not readable* —
  `panes id` answers, `panes last` explains, and `map` says
  `(not prompted yet — no transcript)`. Never report that as UNMATCHED.
- **Hooks are snapshotted at session start.** Every session running when this was
  installed is unstamped for its whole life — no amount of re-stamping reaches
  them. They resolve through `claude agents --json`, which needs no hook and is
  exact; that is the stage that makes an unstamped pane a non-problem rather than
  a guess.
- **Do not match on `#{pane_current_command}`** to find claude panes: on macOS a
  pane reports the parent shell, not the claude child.

## Install

`~/.claude/settings.json` is deliberately **not** in the dotfiles repo — it is
per-machine. Stowing gets you the script; the wiring is a separate step on each
machine:

```json
"SessionStart":     [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-pane-stamp.sh" }] }],
"UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-pane-stamp.sh" }] }],
"SessionEnd":       [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/tmux-pane-stamp.sh" }] }]
```

Verify against a **new** interactive session, then:

```bash
tmux list-panes -a -F '#{pane_id} #{@claude_session}' | awk 'NF==2'
```

## The secondary record

`pane-session register` writes the same three options plus a line to
`~/.claude/pane-registry.ndjson`:

```json
{"at":1785947562,"pane":"%47","session":"43d75c00-…","transcript":"…","cwd":"…","pid":87703,"src":"manual"}
```

It exists for one job the hook cannot do: **retro-stamping a session that started
before the hook did**, run from inside that session. It derives the transcript
path rather than being handed one, so it is the weaker writer — appends are
atomic under `PIPE_BUF` and need no lock (the argument `.claude/hooks/mail.py`
documents), and reads take the newest record whose pid is alive and still reports
that pane.
