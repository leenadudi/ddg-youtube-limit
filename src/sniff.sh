# DNS sniffer for youtube-limit. Root required (tcpdump BPF).
# Stamps an activity file (mtime) whenever a YouTube DNS lookup is seen.
# The orchestrator reads that mtime to decide if the current tick is "active".
YL_DIR="${YL_DIR:-/usr/local/youtube-limit}"

default_iface() {
  local i; i="$(route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}')"
  [ -n "$i" ] && echo "$i" || echo en0
}

# ddg_playing -> exit 0 if DuckDuckGo currently holds a media-playback power
# assertion (a <video>/<audio> element is actively playing). This is the
# continuous "is a video playing" signal; DNS activity only marks the session.
ddg_playing() {
  pmset -g assertions 2>/dev/null | grep -q 'DuckDuckGo).*HTMLMediaElement playback'
}

sniff_loop() {
  local iface; iface="$(default_iface)"
  mkdir -p "$YL_DIR" 2>/dev/null
  # -l line-buffered, -n no name resolution. Any DNS line mentioning a YouTube
  # domain (query or response) counts as activity.
  tcpdump -l -n -i "$iface" 'udp port 53' 2>/dev/null | while IFS= read -r line; do
    case "$line" in
      *youtube.com*|*googlevideo.com*|*ytimg.com*|*youtu.be*)
        : > "$YL_DIR/dns_activity" 2>/dev/null
        ;;
    esac
  done
}
