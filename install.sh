#!/usr/bin/env bash
set -euo pipefail
[ "$(id -u)" = "0" ] || { echo "Run with sudo: sudo bash install.sh"; exit 1; }

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR=/usr/local/youtube-limit
LABEL=com.youtube-limit
PLIST=/Library/LaunchDaemons/$LABEL.plist

mkdir -p "$DIR"
cp "$REPO"/src/lib.sh "$REPO"/src/enforce.sh "$REPO"/src/sniff.sh "$REPO"/src/youtube-limitd.sh "$DIR"/
chmod +x "$DIR/youtube-limitd.sh"
[ -f "$DIR/config.json" ] || cp "$REPO/templates/config.json" "$DIR/config.json"
[ -f "$DIR/state.json" ]  || cp "$REPO/templates/state.json"  "$DIR/state.json"

cp "$REPO/templates/$LABEL.plist" "$PLIST"

# Reload robustly: bootout, wait for teardown (bootstrap races -> EIO otherwise),
# then bootstrap; if it's somehow still registered, just restart it.
launchctl bootout system/$LABEL 2>/dev/null || true
for _ in 1 2 3 4 5 6 7 8; do
  launchctl print system/$LABEL >/dev/null 2>&1 || break
  sleep 1
done
if ! launchctl bootstrap system "$PLIST" 2>/dev/null; then
  launchctl kickstart -k system/$LABEL 2>/dev/null || {
    echo "ERROR: could not load daemon. Try: sudo launchctl bootout system/$LABEL ; then re-run." >&2
    exit 1
  }
fi

echo "Installed. Daemon $LABEL loaded (runs as root)."
echo "Change the limit in $DIR/config.json (daily_limit_minutes), then:"
echo "  sudo launchctl kickstart -k system/$LABEL"
echo "Remove everything: sudo bash uninstall.sh"
