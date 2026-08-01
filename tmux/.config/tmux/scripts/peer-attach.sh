#!/bin/sh
# Open a shell on the OTHER machine, attached to a persistent tmux session there.
#
# Bound to `prefix M` (see ../tmux.conf). `tmux new -A -s main` attaches to the
# session named `main` if it exists and creates it otherwise, so the remote work
# survives the ssh dropping, the laptop sleeping, or the terminal being closed --
# which a bare `ssh` pane does not.
#
# The peer is derived from our own name rather than hardcoded, so this file stays
# byte-identical on both machines.

dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
self=$("$dir/host-label.sh")

case "$self" in
  mini) peer=air ;;
  air) peer=mini ;;
  *)
    tmux display-message -d 4000 "peer-attach: don't know the peer for '$self'"
    exit 0
    ;;
esac

# -t forces a tty: without it the remote tmux refuses to attach ("open terminal
# failed: not a terminal"). Both machines resolve the peer through ~/.ssh/config,
# which pins the user and key, so the bare name is enough.
exec ssh -t "$peer" "tmux new -A -s main"
