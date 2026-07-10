#!/usr/bin/env bash
set -u
YL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export YL_DIR
STATE_FILE="$YL_DIR/state.json"
CONFIG_FILE="$YL_DIR/config.json"
LOG_FILE="/var/log/youtube-limit.log"
ACT_FILE="$YL_DIR/dns_activity"

. "$YL_DIR/lib.sh"; . "$YL_DIR/enforce.sh"; . "$YL_DIR/sniff.sh"

log() { printf '%s %s\n' "$(date '+%Y-%m-%dT%H:%M:%S')" "$1" >> "$LOG_FILE"; }
trim_log() { [ -f "$LOG_FILE" ] || return 0; local n; n=$(wc -l <"$LOG_FILE" 2>/dev/null||echo 0); [ "${n:-0}" -gt 500 ] && { tail -n 200 "$LOG_FILE" >"$LOG_FILE.tmp" && mv "$LOG_FILE.tmp" "$LOG_FILE"; }; }

tick="$(read_field "$CONFIG_FILE" tick_seconds)"; [ -n "$tick" ] || tick=5
minutes="$(read_field "$CONFIG_FILE" daily_limit_minutes)"; [ -n "$minutes" ] || minutes=30
limit="$(limit_seconds "$minutes")"

trim_log; log "youtube-limitd starting (tick=${tick}s limit=${minutes}m)"

# Kill any stale sniffer/tcpdump left by a SIGKILLed prior instance
# (launchctl kickstart -k skips the EXIT trap), then start fresh.
pkill -f "tcpdump -l -n -i" 2>/dev/null || true
sniff_loop &
SNIFF_PID=$!
trap 'kill "$SNIFF_PID" 2>/dev/null; pkill -f "tcpdump -l -n -i" 2>/dev/null' EXIT

now_blocked() { [ "$(read_field "$STATE_FILE" blocked)" = "true" ]; }

# Session latch: a YouTube DNS lookup seen within DNS_WINDOW turns the session
# on; it stays on through DNS-quiet playback and clears after SESSION_GRACE of
# no media playback. A tick counts only while DDG is playing AND in a session.
DNS_WINDOW=180      # seconds: recent YouTube DNS marks/keeps the session live
SESSION_GRACE=120   # seconds of no playback before the session ends
yt_session=0
idle_secs=0

while true; do
  # Is a YouTube DNS lookup recent? (marks this as a YouTube session)
  if [ -f "$ACT_FILE" ]; then
    mt="$(stat -f %m "$ACT_FILE" 2>/dev/null || echo 0)"
    [ $(( $(date +%s) - mt )) -le "$DNS_WINDOW" ] && yt_session=1
  fi

  # Is DuckDuckGo actively playing media right now?
  play=0; ddg_playing && play=1

  if [ "$play" = 1 ]; then
    idle_secs=0
  else
    idle_secs=$(( idle_secs + tick ))
    [ "$idle_secs" -ge "$SESSION_GRACE" ] && yt_session=0
  fi

  # Count the tick only while actually playing within a YouTube session.
  active=0; [ "$play" = 1 ] && [ "$yt_session" = 1 ] && active=1

  result="$(account_tick "$STATE_FILE" "$(today_date)" "$tick" "$limit" "$active")"

  case "$result" in
    RESET)
      resolver_unblock; dns_flush
      log "RESET: new day, block lifted"
      ;;
    BLOCK)
      if ! now_blocked; then
        write_state3 "$STATE_FILE" "$(today_date)" "$(read_field "$STATE_FILE" active_seconds)" true
        resolver_block; dns_flush
        log "BLOCK: budget reached (${minutes}m), YouTube DNS blackholed"
      fi
      ;;
  esac
  sleep "$tick"
done
