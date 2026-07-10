#!/usr/bin/env bash
set -euo pipefail
[ "$(id -u)" = "0" ] || { echo "Run with sudo: sudo bash uninstall.sh"; exit 1; }
LABEL=com.youtube-limit
DIR=/usr/local/youtube-limit

launchctl bootout system/$LABEL 2>/dev/null || true
rm -f /Library/LaunchDaemons/$LABEL.plist

# Remove any active DNS blackhole we created.
for d in youtube.com googlevideo.com ytimg.com youtu.be m.youtube.com; do rm -f "/etc/resolver/$d"; done
dscacheutil -flushcache 2>/dev/null || true; killall -HUP mDNSResponder 2>/dev/null || true

rm -rf "$DIR"
echo "Uninstalled: daemon removed, DNS blackhole cleared, DNS flushed."
