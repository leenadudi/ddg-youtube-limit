#!/usr/bin/env bash
set -u
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/helpers.sh"

# Point the resolver dir at a temp location so we can test without root.
export YL_RESOLVER_DIR="$(mktemp -d)"
. "$here/../src/enforce.sh"

resolver_block
assert_ok "youtube.com resolver file created"     test -f "$YL_RESOLVER_DIR/youtube.com"
assert_ok "googlevideo.com resolver file created"  test -f "$YL_RESOLVER_DIR/googlevideo.com"
assert_ok "ytimg.com resolver file created"        test -f "$YL_RESOLVER_DIR/ytimg.com"
assert_eq "nameserver 0.0.0.0" "$(cat "$YL_RESOLVER_DIR/youtube.com")" "blackhole nameserver written"

# Idempotent: applying twice is fine.
resolver_block
assert_ok "still present after re-apply" test -f "$YL_RESOLVER_DIR/youtube.com"

resolver_unblock
assert_fail "youtube.com file removed"    test -f "$YL_RESOLVER_DIR/youtube.com"
assert_fail "googlevideo.com file removed" test -f "$YL_RESOLVER_DIR/googlevideo.com"

rmdir "$YL_RESOLVER_DIR" 2>/dev/null || rm -rf "$YL_RESOLVER_DIR"
finish
