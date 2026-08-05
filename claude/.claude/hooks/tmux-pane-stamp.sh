#!/usr/bin/env bash
# Stamps @claude_session / @claude_transcript / @claude_cwd onto the tmux pane
# that owns this Claude Code process. tmux is the registry: the stamp dies with
# the pane, so there is no stale state to reap.
#
# Wired to SessionStart (startup/resume/clear/compact), UserPromptSubmit (the
# re-stamp) and SessionEnd (the clear). See ~/.claude/skills/panes/.
#
# MUST stay silent on stdout: for SessionStart and UserPromptSubmit, anything
# printed there is injected into Claude's context. Every tmux call is redirected
# and the script always exits 0 — a non-zero, non-2 exit puts a hook-error notice
# in the transcript on every single prompt.

payload=$(cat)

# Not in tmux, or TMUX_PANE inherited from a parent that owns a pane this process
# does not -> no-op. Testing $TMUX as well as $TMUX_PANE is what makes a process
# launched outside tmux stop stamping somebody else's pane.
[ -n "$TMUX" ] && [ -n "$TMUX_PANE" ] || exit 0
command -v tmux >/dev/null 2>&1 || exit 0

# One jq, not four: UserPromptSubmit runs this on every prompt.
IFS=$'\t' read -r event sid tpath cwd <<<"$(
  jq -r '[.hook_event_name, .session_id, .transcript_path, .cwd]
         | map(. // "") | @tsv' <<<"$payload" 2>/dev/null
)"

if [ "$event" = "SessionEnd" ]; then
  for opt in @claude_session @claude_transcript @claude_cwd; do
    tmux set -p -u -t "$TMUX_PANE" "$opt" >/dev/null 2>&1
  done
  exit 0
fi

[ -n "$sid" ] || exit 0

# transcript_path comes from the payload rather than being derived from the cwd.
# Deriving it means reimplementing Claude Code's slug rule (every / and . becomes
# a -), which is a guess about someone else's private layout.
tmux set -p -t "$TMUX_PANE" @claude_session    "$sid"   >/dev/null 2>&1
[ -n "$tpath" ] && tmux set -p -t "$TMUX_PANE" @claude_transcript "$tpath" >/dev/null 2>&1
[ -n "$cwd" ]   && tmux set -p -t "$TMUX_PANE" @claude_cwd        "$cwd"   >/dev/null 2>&1
exit 0
