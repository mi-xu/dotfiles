---
name: panes
description: Resolve a tmux pane to the Claude Code session running in it, and read that session's messages without loading its transcript. Use whenever a request names another pane — "what is pane 1.3 doing", "read the last message from %44", "which session is in window 2", "what did the other pane conclude" — and before scraping a pane's scrollback to work out who is who. Also the identification step for /collision and /sync.
---

# panes — which session is in that pane, and what did it just say

Mike points at a pane. You need the session behind it, usually to read what it
said. Scraping scrollback answers neither question well: it is capped, it is
wrapped, it holds only what is still on screen, and it cannot tell two panes
working the same subject apart.

```bash
P=~/.claude/skills/panes/pane-session

$P map                      # every pane running a session, and how each was matched
$P map --window 1           # one window
$P last 1.3                 # the last assistant message from that pane's session
$P last 1.3 -n 3 -v         # last three, with role and timestamp
$P last %44 --role any      # ids work anywhere a spec does
$P id 1.3                   # session id      $P path 1.3   # transcript path
$P pid 1.3                  # the claude pid  (needs no transcript at all)
```

`last` reads **backwards in 64 KB blocks** and stops at the first match. Never
`Read` a transcript: they reach 8 MB, a single line can hold an entire tool
payload, and `Read` would truncate at 2000 lines having told you nothing.

## How the pane is matched, and how much to trust it

`map` prints the stage that produced each row. They are not equally good.

| via | Trust | What it is |
| --- | --- | --- |
| `tmux` | exact | `@claude_session` / `@claude_transcript` / `@claude_cwd`, stamped on the pane by the session's own hook. tmux holds them and destroys them with the pane, so they cannot go stale — see [pane-registry.md](pane-registry.md) |
| `agents` | exact | `claude agents --json` (v2.1.145+) joined pid → tty → pane. The officially supported read path, and the only exact source needing **no hook** — so it is what covers every session started before the stamp was installed |
| `registry` | exact | the same binding in `~/.claude/pane-registry.ndjson`, for a session retro-stamped by `register` |
| `title` | exact | Claude Code writes an `ai-title` entry holding precisely the string it sets the pane title to |
| `content` | inferred | screen fingerprint scored against transcripts; prints `score/runner-up` and flags `⚠ contested` |
| `UNMATCHED` | — | nothing could be keyed. This is the honest answer and it is never a guess |

A pane can be **identified but not readable**: a session that has started and not
been prompted has written no transcript. `id` and `path` answer, `last` says why,
and `map` marks it `(not prompted yet — no transcript)`. That is not UNMATCHED.

Two more things the stamp gives you, without this tool:

```bash
tmux show -p -t %14 -qv @claude_session                       # id, one call
sid=$(tmux show -p -t %14 -qv @claude_session)                # and resume it —
dir=$(tmux show -p -t %14 -qv @claude_cwd)                    # --resume is
(cd "$dir" && claude --resume "$sid")                         # directory-scoped
```

Pane titles are **stale descriptions but valid identifiers**. `/collision` is right
that a pane titled "Plan workout app initial development" may be building a
keyboard grammar — that makes the title useless for *summarising* a session and
still exact for *identifying* one. Do not read a session's subject off its title.

## Rules this tool follows, and you should too

- **Never print captured pane text.** Echoing a pane's screen into your own
  transcript makes your session match every later content search. The `id`,
  `path` and `map` verbs deliberately emit no pane text at all.
- **Assignment is mutually exclusive.** Two panes on one subject each score well
  on the other's transcript, and a per-pane ambiguity check cannot see it — each
  looks unambiguous alone while both claim one file. A claimed transcript leaves
  the pool.
- **A wrong mapping is worse than none.** You would read someone else's session
  and never know. Prefer `UNMATCHED`.
- **Key on `%44`, never on `1.3`.** Indices shift whenever a pane is closed or
  moved; ids never change and tmux never reuses one.
- **`$TMUX_PANE` is the only correct source for your own pane.** `tmux
  display-message -p '#{pane_id}'` with no `-t` returns the *focused* pane.

## Traps that cost real time here

- A live `claude` holds **no** per-session file handle — no transcript fd, no
  lock, no socket. `lsof` finds nothing, and concluding from that "the link must
  be inferred" is wrong: the link exists, it just faces inward
  (`CLAUDE_CODE_SESSION_ID` is set for child processes, not on the claude process
  itself, so `ps eww` on the claude pid will never show it).
- **Do not use `pgrep`** to find claude processes. On macOS it skips the calling
  process's own ancestors, so a session looking for itself silently vanishes from
  the results with no error. Use `ps -Ao pid=,comm=`.
- **Join pid → pane on the tty, not `$TMUX_PANE`.** Each pane owns its own pty, so
  the tty is where a process actually runs; `TMUX_PANE` is inherited and a child
  can carry the id of a pane it does not own. Two subprocesses whatever the pane
  count:
  ```bash
  tmux list-panes -a -F '#{pane_id} #{pane_tty}'
  ps -Ao pid=,tty=,comm=
  ```
- **Never match on `#{pane_current_command}`** to find a claude pane. On macOS a
  pane reports its parent shell, never the claude child inside it — here every
  pane reports the version string `2.1.222`.
- The transcript directory is the cwd with `/` **and `.`** replaced by `-`.
  Forgetting the dot breaks every dotted path such as `~/.claude`.

## Related

- [pane-registry.md](pane-registry.md) — the hook-written registry, what it
  survives, and how to install it (it is **not** installed by stowing this skill;
  `~/.claude/settings.json` is per-machine).
- `moros:apps/catchup/panes.ts` — the same resolution in TypeScript, inside the
  catchup app. It is where the title join and the mutual-exclusion rule came
  from. Two implementations of one idea: if either changes, check the other.
