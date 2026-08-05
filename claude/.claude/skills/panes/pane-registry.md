# The registry, and what it survives

`pane-session register` writes one line binding a pane to the session running in
it. Hooks call it; nothing else needs to. This file is the reasoning behind that
design and the honest list of what it does and does not cover.

## Why it can be exact

A session knows its own identity, and a hook runs where that identity is visible:

```
CLAUDE_CODE_SESSION_ID=43d75c00-dccd-4931-b658-f0fbbc4492e7
TMUX_PANE=%47
```

Both are present in **every child process Claude Code spawns** — Bash tool calls
and hook commands alike. They are *not* in the `claude` process's own environ, so
`ps eww` on the claude pid shows `TMUX_PANE` but never the session id. Probing the
process from outside and concluding "there is no link" is the specific mistake
this file exists to stop; the link is real, it just faces inward.

`.moros/mail/$TMUX_PANE.ndjson` in the moros repo already relies on the same fact.

## Two records, and the tmux one is better

`register` writes the binding twice, because the two have different lifetimes.

**The pane option** is the primary key, and predates this skill — the Air's
SessionStart hook has been stamping it, and `prefix f` (`tmux-fork-claude`,
`tmux.conf:136`) reads it to fork the session running in a pane:

```bash
tmux set -p -t "$TMUX_PANE" @claude_session "$CLAUDE_CODE_SESSION_ID"
tmux display-message -pt 1.3 '#{@claude_session}'      # read it back
```

tmux owns the state, keyed on the pane, so there is nothing to invalidate: the
option travels with a pane moved between windows and is destroyed with it. No
liveness check, no stale lines, no file. **Do not rename `@claude_session`** —
the fork binding reads it.

The mini was never stamping it, so `prefix f` there was silently doing nothing.
Installing this fixes that as a side effect.

**The registry file** is the secondary, and earns its place by remembering what
the pane option cannot: the transcript path and cwd, and the binding of a pane
that has since died — which is what `map` needs and what makes a cold lookup one
read instead of an `lsof`.

Append-only NDJSON at `~/.claude/pane-registry.ndjson`, one line per event:

```json
{"at":1785950000,"pane":"%47","session":"43d75c00-…","transcript":"/Users/…/43d75c00-….jsonl","cwd":"/Users/nunu/code/moros","pid":87703,"src":"SessionStart"}
```

Appends under `PIPE_BUF` are atomic, so concurrent sessions starting at once need
no lock — the same argument `.claude/hooks/mail.py` documents under "Why appends
need no lock".

Reads take the **newest still-valid** record for a pane, not simply the newest:
valid means the recorded pid is alive, that pid's `TMUX_PANE` still equals the
pane, and the transcript still exists. That check is what makes a stale line
harmless rather than wrong.

## What it survives

| Event | Survives | Why |
| --- | --- | --- |
| Pane moved to another window, or reordered | **yes** | keyed on `%47`, not `1.3`. tmux never changes a pane id on move and never reuses one. Window/pane *indices* shift constantly; resolve them to an id at query time. |
| Pane closed | **yes** | the entry goes stale, and the pid+pane liveness check rejects it. Because tmux never reuses an id, a dead pane's id can never be silently re-bound to a different session. |
| `/clear` | **yes** | new session id, `SessionStart` fires with `source=clear`, a fresh line lands. |
| `/compact` | **yes** | id normally unchanged; re-stamped either way. |
| `claude --resume`, possibly in a different pane | **yes** | `SessionStart` fires with `source=resume` and binds the pane it resumed in. |
| Session started outside tmux | **n/a** | no `TMUX_PANE`; the register verb writes nothing. |
| Crash, `kill -9`, machine reboot | **degrades cleanly** | no hook fires, so the line is stale — and the liveness check rejects it. Never a wrong answer, only a missing one. |
| A transient `claude -p …` child inside a pane | **yes** | it registers its own short-lived pid, which dies; "newest *valid*" then falls through to the real session's line. |

## The one real gap

A hook only covers sessions started **after** it is installed. The five sessions
running when this was written predate it and are invisible to the registry, which
is why `pane-session` keeps two fallbacks behind it:

1. **registry** — exact, by construction
2. **ai-title join** — exact; Claude Code writes an `ai-title` entry whose value
   is precisely the tmux pane title, so the title is a real key even though pane
   titles are famously stale *descriptions*
3. **content fingerprint** — inferred, mutually exclusive, and flagged contested

Registering on `SessionStart` alone would also miss any future path that changes a
session id without firing it. Re-stamping on `UserPromptSubmit` closes that: the
write is skipped when the binding is unchanged, so the steady-state cost is one
read of the last line per prompt, and the registry self-heals within one turn
instead of staying wrong until the session restarts.

## Install

`~/.claude/settings.json` is deliberately **not** in the dotfiles repo — it is
per-machine. Stowing this skill does not install the hook; that has to be added on
each machine separately:

```json
"SessionStart":     [{ "hooks": [{ "type": "command", "command": "~/.claude/skills/panes/pane-session register --src SessionStart -q || true" }] }],
"UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/skills/panes/pane-session register --src UserPromptSubmit -q || true" }] }],
"SessionEnd":       [{ "hooks": [{ "type": "command", "command": "[ -n \"$TMUX_PANE\" ] && tmux set -p -u -t \"$TMUX_PANE\" @claude_session >/dev/null 2>&1 || true" }] }]
```

Keep any existing bare `tmux set … @claude_session` SessionStart hook alongside
this rather than replacing it. It is redundant now, but it needs no python and no
skill on disk, so it keeps `prefix f` working if either is missing.

`-q` matters on `SessionStart`: that hook's stdout is injected into the session's
context, and a registry line is not worth a paragraph of it.

Both end in `|| true`. A registry that cannot be written is worth strictly less
than a session that starts.
