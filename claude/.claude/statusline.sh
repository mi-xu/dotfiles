#!/bin/bash
# Claude Code status line
#   <model> · <effort> · <context> · <5h left> <5h resets> · <7d left> <7d resets>
#   e.g.  opus · xhigh · 24% ctx · 98% 4h · 58% 3d
#
# Each rate limit bucket is its own section and carries its own reset clock --
# five_hour and seven_day reset independently. Percentages are what is REMAINING
# (the payload reports used, so this inverts it), floored so the figure never
# overstates the budget left. Times are relative to now in a single unit.
#
# Deliberately left-aligned. Right-aligning any of this means baking pad spaces
# sized to the pane width into the string, and Claude Code does not re-run the
# status line on terminal resize -- the refresh is driven by message/token/model/
# mode changes only, and Ink just re-renders the cached string. After a resize
# the padding is stale until the next run, and narrowing truncates the right end
# (the box uses wrap="truncate"), so the trailing figures disappear. Left-aligned
# is correct at every width with no polling and no width lookup.
#
# Only five_hour and seven_day are available here; the statusline payload
# hard-codes those two. Opus/Sonnet-specific weekly buckets exist inside Claude
# Code but are never forwarded to this script.
#
# Below the display line, this also samples `.rate_limits` into
# ~/.claude/rate-limit-log.ndjson -- moros/apps/tokens' own data, building
# toward a weekly-quota burndown chart it does not have yet. See that block's
# own comment for the throttling.

input=$(cat)

# Single jq pass. The parens around the array matter: jq's `|` binds looser than
# `,`, so a bare `[...] | join(...), (.rate_limits...)` would evaluate the
# rate-limit path against the joined result instead of the root object.
# `now` is jq's own clock, which avoids spawning date(1).
out=$(jq -r 2>/dev/null '
  def pct: floor | tostring;

  # Relative time in the coarsest single unit that still reads exactly.
  # Each threshold is tested on the ROUNDED value of the unit below it, so 59m40s
  # becomes "1h" rather than "60m" and 23.6h becomes "1d" rather than "24h".
  def rel($s):
    if $s <= 0 then "now"
    else ($s / 60 | round) as $m
     | if   $m < 1  then "<1m"
       elif $m < 60 then ($m | tostring) + "m"
       else ($s / 3600 | round) as $h
        | if $h < 24 then ($h | tostring) + "h"
          else ($s / 86400 | round | tostring) + "d" end
       end
    end;

  # One rate limit section: "<remaining>% <resets in>". Either half drops out on
  # its own if absent, and the section disappears entirely if the bucket is null.
  def bucket($b):
    if $b == null then empty
    else [ ($b.used_percentage | if . == null then empty else ((100 - .) | pct) + "%" end),
           ($b.resets_at       | if . == null then empty else rel(. - now) end) ]
         | join(" ")
    end;

  [
    # model: first word of the display name, lowercased ("Opus 5 (1M context)" -> "opus")
    ((.model.display_name // "") | split(" ")[0] // "" | ascii_downcase),

    # effort: only present on models that support it
    (.effort.level // ""),

    # context window usage
    (.context_window as $c
     | if ($c.context_window_size // 0) > 0 then
         (($c.used_percentage
           // (($c.total_input_tokens // 0) / $c.context_window_size * 100)) | pct) + "% ctx"
       else "" end),

    bucket(.rate_limits.five_hour),
    bucket(.rate_limits.seven_day)
  ]
  | map(select(. != "")) | join(" · ")
' <<<"$input")

[ -n "$out" ] && printf "\033[2m%s\033[0m\n" "$out"

# Rate-limit sampling. No more than once every ten minutes across every pane
# on this machine -- a weekly burndown chart gets nothing from finer
# resolution than that, and this hook sits on Claude Code's own render path,
# so the common case (skip) has to stay a single stat() and nothing else.
# `rate_limits` is account-wide, so one machine's log already covers the
# whole subscription; mini and air both logging is redundant, not wrong.
#
# The ten-minute gate is a stamp file's mtime, checked with no lock: two
# panes racing past a stale stamp in the same instant both write, which is
# at most two near-identical rows a few ms apart, not corruption -- and a
# line this short is a single atomic `>>` regardless, so concurrent writers
# can never interleave one.
RATE_LOG=~/.claude/rate-limit-log.ndjson
RATE_STAMP=~/.claude/rate-limit-log.stamp
RATE_THROTTLE_S=600

now_s=$(date +%s)
last_s=$(stat -f %m "$RATE_STAMP" 2>/dev/null || echo 0)
if [ $((now_s - last_s)) -ge "$RATE_THROTTLE_S" ]; then
  machine_label=$(~/.config/tmux/scripts/host-label.sh 2>/dev/null || echo unknown)
  # `.rate_limits` is absent until a subscriber's first API response of the
  # session -- `select` drops the line rather than logging a row of nulls.
  line=$(jq -c --arg ts "$now_s" --arg machine "$machine_label" \
    'select(.rate_limits != null) | {ts: ($ts | tonumber), machine: $machine, rate_limits}' \
    <<<"$input" 2>/dev/null)
  if [ -n "$line" ]; then
    printf '%s\n' "$line" >> "$RATE_LOG"
    touch "$RATE_STAMP" 2>/dev/null
  fi
fi

exit 0
