# Pure logic and fixed-schema JSON I/O for youtube-limit.
# No third-party dependencies. Schema is fixed and simple, so we use
# text extraction rather than a JSON parser.

# read_field FILE KEY -> echoes value (string contents or bare number), or empty.
read_field() {
  local file="$1" key="$2"
  [ -f "$file" ] || return 0
  # Try quoted string value first: "key": "value"
  local v
  v="$(sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\\([^\"]*\\)\".*/\\1/p" "$file")"
  if [ -n "$v" ]; then printf '%s' "$v"; return 0; fi
  # Fall back to numeric value: "key": 123
  v="$(sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\\([0-9][0-9]*\\).*/\\1/p" "$file")"
  printf '%s' "$v"
}

# write_state FILE DATE SECONDS -> overwrites FILE with the state schema.
write_state() {
  local file="$1" date="$2" seconds="$3"
  printf '{\n  "date": "%s",\n  "seconds_used": %s\n}\n' "$date" "$seconds" > "$file"
}

# today_date -> local calendar date YYYY-MM-DD.
today_date() { date +%F; }

# limit_seconds MINUTES -> MINUTES * 60.
limit_seconds() { printf '%s' "$(( $1 * 60 ))"; }

# should_block SECONDS_USED LIMIT_SECONDS -> exit 0 if at/over limit.
should_block() { [ "$1" -ge "$2" ]; }

# write_state3 FILE DATE ACTIVE_SECONDS BLOCKED -> v3 (DNS-only) state schema.
write_state3() {
  local file="$1" date="$2" active="$3" blocked="$4"
  printf '{\n  "date": "%s",\n  "active_seconds": %s,\n  "blocked": "%s"\n}\n' \
    "$date" "$active" "$blocked" > "$file"
}

# account_tick STATE_FILE TODAY TICK_SECONDS LIMIT_SECONDS ACTIVE
# ACTIVE=1 means this tick counts toward the budget (DDG playing a YouTube video).
# Updates state, echoes RESET | BLOCK | ACTIVE | OK.
account_tick() {
  local sf="$1" today="$2" tick="$3" limit="$4" dns="$5"
  local date active blocked
  date="$(read_field "$sf" date)"
  active="$(read_field "$sf" active_seconds)"; [ -n "$active" ] || active=0
  blocked="$(read_field "$sf" blocked)"; [ -n "$blocked" ] || blocked=false

  if [ "$date" != "$today" ]; then
    write_state3 "$sf" "$today" 0 false
    printf 'RESET'; return 0
  fi

  local acted=0
  if [ "$dns" = "1" ]; then active=$(( active + tick )); acted=1; fi
  write_state3 "$sf" "$date" "$active" "$blocked"

  if should_block "$active" "$limit"; then printf 'BLOCK'
  elif [ "$acted" = "1" ]; then printf 'ACTIVE'
  else printf 'OK'; fi
}
