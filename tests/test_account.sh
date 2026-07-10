#!/usr/bin/env bash
set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/helpers.sh"
. "$here/../src/lib.sh"

st="$(mktemp)"

# New day resets.
write_state3 "$st" "2026-07-09" 1700 true
out="$(account_tick "$st" "2026-07-10" 5 1800 0)"
assert_eq "RESET" "$out" "date change -> RESET"
assert_eq "2026-07-10" "$(read_field "$st" date)" "date rolled"
assert_eq "0" "$(read_field "$st" active_seconds)" "active reset to 0"
assert_eq "false" "$(read_field "$st" blocked)" "blocked reset to false"

# DNS-active tick accumulates.
out="$(account_tick "$st" "2026-07-10" 5 1800 1)"
assert_eq "ACTIVE" "$out" "dns active -> ACTIVE"
assert_eq "5" "$(read_field "$st" active_seconds)" "active += tick"

# Idle tick (no dns) does not accumulate.
out="$(account_tick "$st" "2026-07-10" 5 1800 0)"
assert_eq "OK" "$out" "no dns -> OK"
assert_eq "5" "$(read_field "$st" active_seconds)" "active unchanged when idle"

# Reaching the limit while active -> BLOCK.
write_state3 "$st" "2026-07-10" 1795 false
out="$(account_tick "$st" "2026-07-10" 5 1800 1)"
assert_eq "BLOCK" "$out" "crossing limit -> BLOCK"
assert_eq "1800" "$(read_field "$st" active_seconds)" "active at 1800"

# Over limit, idle tick still reports BLOCK (enforcement stays on).
write_state3 "$st" "2026-07-10" 2000 true
out="$(account_tick "$st" "2026-07-10" 5 1800 0)"
assert_eq "BLOCK" "$out" "over limit, idle -> still BLOCK"

rm -f "$st"
finish
