#!/bin/sh
# Print the hostname shown in the tmux status line, preferring the Tailscale
# MagicDNS name whenever the tailnet is up.
#
# The local hostnames are useless for telling these boxes apart -- `hostname -s`
# reports `nunus-house` on mini, `air-2` on air, and `strongboy` inside WSL,
# while the tailnet names are `mini`, `air` and `wsl`, which is what we actually
# address them by over ssh. `strongboy` is the worst of them: it is the name of
# the Windows host, and the Windows side is a *separate* tailnet node, so the
# fallback answer there is actively misleading. Falls back to the local short
# name anyway when tailscale is stopped, logged out, or absent.
#
# tmux re-runs #() on every status refresh, and `tailscale status --json` is far
# too heavy for that path, so the answer is cached for a minute.

CACHE="${TMPDIR:-/tmp}/tmux-host-label.$(id -u)"
TTL=60
# The macOS app bundle does not exist on Linux, where the CLI is just on PATH.
# Hardcoding the bundle made this script answer `strongboy` on WSL forever.
TS="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
[ -x "$TS" ] || TS=$(command -v tailscale 2>/dev/null)

# macOS has shipped /usr/bin/jq since Ventura; on Linux it may be elsewhere.
JQ=$(command -v jq 2>/dev/null)

label=""

# A cache hit fills in `label` rather than printing and exiting here. Returning
# early skipped the --set handling at the bottom, so a warm cache made
# `host-label.sh --set` write the name to stdout -- nowhere, when run from
# tmux's run-shell -- instead of setting @host_label. That left the status line
# rendering ":0" instead of "air:0", and only when tmux happened to start within
# the TTL of a previous run, which is why it survived testing.
cached=0
if [ -r "$CACHE" ]; then
  now=$(date +%s)
  # `stat -f` is BSD "filesystem info" on GNU coreutils, which *succeeds* and
  # prints a multi-line block. That fed garbage into $(()) below, and dash
  # aborts the whole script on an arithmetic syntax error -- so on WSL this
  # exited 2 and printed nothing whenever the cache was warm. Try GNU first,
  # then BSD, then refuse anything that is not a plain integer.
  mtime=$(stat -c %Y "$CACHE" 2>/dev/null || stat -f %m "$CACHE" 2>/dev/null) || mtime=0
  case "$mtime" in ''|*[!0-9]*) mtime=0 ;; esac
  if [ "$((now - mtime))" -lt "$TTL" ]; then
    label=$(cat "$CACHE")
    [ -n "$label" ] && cached=1
  fi
fi

if [ -z "$label" ] && [ -n "$TS" ] && [ -x "$TS" ] && [ -n "$JQ" ]; then
  # Only trust the tailnet name while the backend is actually Running -- DNSName
  # stays populated after `tailscale down`, which would otherwise report a name
  # we can no longer be reached at. DNSName is FQDN-with-trailing-dot
  # ("mini.taileaf610.ts.net."), so keep the first label.
  label=$("$TS" status --json 2>/dev/null |
    "$JQ" -r 'if .BackendState == "Running"
                    then ((.Self.DNSName // "") | split(".")[0])
                    else "" end' 2>/dev/null)
fi

[ -n "$label" ] || label=$(hostname -s)

# Only on a recompute: rewriting on every read would keep pushing the mtime
# forward and the entry would never expire, so a stale name could outlive the
# TTL indefinitely. Written via a temp file so a concurrent reader never sees a
# half-written cache and renders a truncated hostname.
if [ "$cached" -eq 0 ]; then
  printf '%s' "$label" > "$CACHE.$$" 2>/dev/null && mv -f "$CACHE.$$" "$CACHE" 2>/dev/null
fi

# `--set` stores the answer in a tmux option instead of printing it. tmux.conf
# calls it that way at load, because `#()` does not expand when it is nested
# inside another option (@catppuccin_session_text) -- it renders empty. Resolving
# once up front also keeps `tailscale status` off the status-refresh path
# entirely. The label is fixed for the life of the server; `prefix r` re-runs
# this if the tailnet came up after tmux started.
if [ "${1:-}" = "--set" ]; then
  tmux set -g @host_label "$label"
else
  printf '%s' "$label"
fi
