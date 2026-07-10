#!/usr/bin/env bash
set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/helpers.sh"
. "$here/../src/lib.sh"

tmp="$(mktemp)"
printf '{\n  "date": "2026-07-10",\n  "seconds_used": 120\n}\n' > "$tmp"

assert_eq "2026-07-10" "$(read_field "$tmp" date)" "read_field reads string value"
assert_eq "120" "$(read_field "$tmp" seconds_used)" "read_field reads numeric value"
assert_eq "" "$(read_field "$tmp" missing)" "read_field returns empty for missing key"

write_state "$tmp" "2026-07-11" 45
assert_eq "2026-07-11" "$(read_field "$tmp" date)" "write_state persists date"
assert_eq "45" "$(read_field "$tmp" seconds_used)" "write_state persists seconds"

assert_eq "1800" "$(limit_seconds 30)" "limit_seconds converts minutes"
assert_ok   "block when over limit"     should_block 1800 1800
assert_ok   "block when well over"       should_block 2000 1800
assert_fail "no block when under limit"  should_block 1799 1800
assert_eq "$(date +%F)" "$(today_date)" "today_date matches system date"

rm -f "$tmp"
finish
