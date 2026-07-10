# DNS-blackhole enforcement for youtube-limit. macOS-only. Root required to
# write /etc/resolver. Honors YL_DRY_RUN and YL_RESOLVER_DIR (for tests).
YL_RESOLVER_DIR="${YL_RESOLVER_DIR:-/etc/resolver}"
YL_RESOLVER_DOMAINS="youtube.com googlevideo.com ytimg.com youtu.be m.youtube.com"

# resolver_block: point YouTube domain trees at a dead nameserver so the system
# resolver refuses to resolve them (covers wildcard *.googlevideo.com CDN).
resolver_block() {
  if [ "${YL_DRY_RUN:-0}" = "1" ]; then echo "+ resolver_block $YL_RESOLVER_DOMAINS"; return 0; fi
  mkdir -p "$YL_RESOLVER_DIR"
  local d
  for d in $YL_RESOLVER_DOMAINS; do printf 'nameserver 0.0.0.0\n' > "$YL_RESOLVER_DIR/$d"; done
}

resolver_unblock() {
  if [ "${YL_DRY_RUN:-0}" = "1" ]; then echo "+ resolver_unblock $YL_RESOLVER_DOMAINS"; return 0; fi
  local d
  for d in $YL_RESOLVER_DOMAINS; do rm -f "$YL_RESOLVER_DIR/$d"; done
}

dns_flush() {
  if [ "${YL_DRY_RUN:-0}" = "1" ]; then echo "+ dscacheutil -flushcache; killall -HUP mDNSResponder"; return 0; fi
  dscacheutil -flushcache 2>/dev/null; killall -HUP mDNSResponder 2>/dev/null || true
}
