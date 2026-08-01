#!/bin/sh
# Open a shell on the OTHER machine, attached to a persistent tmux session there.
#
# Usage: peer-attach.sh [session-name]     (default: main)
#
# This is the whole "connect to the other machine" primitive, deliberately
# knowing nothing about panes or windows. Splitting and choosing a machine are
# independent decisions, so they compose rather than being welded together:
# tmux's `peer` key table runs this inside whatever split you asked for, and
# ~/.local/bin/peer symlinks here so you can type `peer` in a pane you made any
# other way -- including one that already exists.
#
# `tmux new -A -s <name>` attaches to that session if it exists and creates it
# otherwise, so remote work survives the ssh dropping, the laptop sleeping, or
# the terminal being closed -- which a bare `ssh` pane does not.
#
# The peer is derived from our own name rather than hardcoded, so this file
# stays byte-identical on both machines.

set -u

session="${1:-main}"

# Deliberately a fixed path rather than one derived from $0: ~/.local/bin/peer is
# a symlink to this file, so $0's directory is ~/.local/bin when invoked that way
# and the sibling lookup finds nothing. ~/.config/tmux is itself a symlink into
# the dotfiles checkout and is the one location guaranteed on both machines.
self=$("$HOME/.config/tmux/scripts/host-label.sh" 2>/dev/null)

case "$self" in
  mini) peer=air ;;
  air) peer=mini ;;
  *)
    msg="peer-attach: don't know the peer for '${self:-<unknown>}'"
    # Reachable from a tmux binding AND from a bare shell, so report through
    # whichever is actually watching. In a binding, stderr goes nowhere.
    if [ -n "${TMUX:-}" ]; then
      tmux display-message -d 4000 "$msg"
    else
      printf '%s\n' "$msg" >&2
    fi
    exit 1
    ;;
esac

# The session name is interpolated into a nested quoting context below; keep it
# to characters that cannot break out of it.
case "$session" in
  *[!A-Za-z0-9._-]*)
    msg="peer-attach: bad session name '${session}' (use letters, digits, . _ -)"
    if [ -n "${TMUX:-}" ]; then tmux display-message -d 4000 "$msg"; else printf '%s\n' "$msg" >&2; fi
    exit 1
    ;;
esac

# -t forces a tty: without it the remote tmux refuses to attach ("open terminal
# failed: not a terminal"). Both machines resolve the peer through ~/.ssh/config,
# which pins the user and key, so the bare name is enough.
#
# `zsh -lc` is load-bearing, not decoration: a non-interactive ssh gets a PATH of
# /usr/bin:/bin:/usr/sbin:/sbin (plus cargo) with no homebrew on it, so a bare
# `tmux` is not found. The failure is invisible from a tmux binding -- the
# command dies instantly and takes the new pane down with it, so the split looks
# like it silently never happened. A login shell also keeps this working if the
# two machines ever disagree on their homebrew prefix.
exec ssh -t "$peer" "zsh -lc 'tmux new -A -s ${session}'"
