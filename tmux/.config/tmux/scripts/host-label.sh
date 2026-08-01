#!/bin/sh
# Print the hostname shown in the tmux status line, preferring the Tailscale
# MagicDNS name whenever the tailnet is up.
#
# The local hostnames are useless for telling these boxes apart -- `hostname -s`
# reports `nunus-house` on mini and `air-2` on air, while the tailnet names are
# `mini` and `air`, which is what we actually address them by over ssh. Falls
# back to the local short name when tailscale is stopped, logged out, or absent.
#
# tmux re-runs #() on every status refresh, and `tailscale status --json` is far
# too heavy for that path, so the answer is cached for a minute.

CACHE="${TMPDIR:-/tmp}/tmux-host-label.$(id -u)"
TTL=60
TS="/Applications/Tailscale.app/Contents/MacOS/Tailscale"

if [ -r "$CACHE" ]; then
  now=$(date +%s)
  mtime=$(stat -f %m "$CACHE" 2>/dev/null || echo 0)
  if [ "$((now - mtime))" -lt "$TTL" ]; then
    cat "$CACHE"
    exit 0
  fi
fi

label=""
if [ -x "$TS" ] && [ -x /usr/bin/jq ]; then
  # Only trust the tailnet name while the backend is actually Running -- DNSName
  # stays populated after `tailscale down`, which would otherwise report a name
  # we can no longer be reached at. DNSName is FQDN-with-trailing-dot
  # ("mini.taileaf610.ts.net."), so keep the first label.
  label=$("$TS" status --json 2>/dev/null |
    /usr/bin/jq -r 'if .BackendState == "Running"
                    then ((.Self.DNSName // "") | split(".")[0])
                    else "" end' 2>/dev/null)
fi

[ -n "$label" ] || label=$(hostname -s)

# Write via a temp file so a concurrent status refresh never reads a half-written
# cache and renders a truncated hostname.
printf '%s' "$label" > "$CACHE.$$" 2>/dev/null && mv -f "$CACHE.$$" "$CACHE" 2>/dev/null
printf '%s' "$label"
