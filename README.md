# ddg-youtube-limit (root daemon, DNS-based)

Limits daily YouTube watching in the DuckDuckGo browser on macOS. DuckDuckGo has
no extensions and a locked-down accessibility tree, so this uses a small **root
launchd daemon** that watches DNS: it measures active watch-time from YouTube
DNS lookups, and once you pass a daily budget it hard-blocks YouTube by
blackholing its domains in the system resolver. Resets at midnight.

> Tested on macOS 15 (Sequoia) with the DuckDuckGo browser. Requires admin.
> Relies on DuckDuckGo using the system DNS resolver (it does today; would break
> if it adopts DNS-over-HTTPS).

## Install (requires admin)

    git clone https://github.com/leenadudi/ddg-youtube-limit.git
    cd ddg-youtube-limit
    sudo bash install.sh

Change the limit in `/usr/local/youtube-limit/config.json`
(`daily_limit_minutes`, default 30), then:

    sudo launchctl kickstart -k system/com.youtube-limit

## How it works

- A DNS sniffer (`tcpdump`, port 53) marks activity whenever the browser looks
  up `youtube.com` / `googlevideo.com` / `ytimg.com`. During playback YouTube
  continuously resolves rotating `googlevideo` segment servers, so this reliably
  tracks active watching.
- Each tick, if there was YouTube DNS activity, time accrues toward the budget.
- Over budget → the daemon writes `/etc/resolver/{youtube.com,googlevideo.com,
  ytimg.com,...}` pointing at a dead nameserver, so the system resolver refuses
  to resolve YouTube (including the wildcard CDN). A playing video stalls within
  seconds when it can't fetch its next segment, and new loads fail. Lifts
  automatically at midnight.

## Uninstall

    sudo bash uninstall.sh

Removes the daemon, clears the `/etc/resolver` blackhole, flushes DNS.

## Tests

    bash tests/run.sh    # pure logic (accounting) + resolver enforcement

## Limitations

- Relies on DuckDuckGo using the system DNS resolver (confirmed; would break if
  it moved to DoH).
- Counts whenever YouTube is being used (foreground or background), not strictly
  foreground viewing.
- Cutoff of an already-playing video is within a few seconds (buffer drain +
  failed next-segment lookup), not literally instant.
- Enforcement runs only while the daemon is loaded.

## Why not pf / packet-level blocking?

Investigated and rejected: YouTube video is QUIC/UDP to Google IPs that don't
match the sniffed DNS `A` records (QUIC uses HTTPS-record IP hints and Google
coalesces/rotates addresses), so an IP-table approach can neither count nor
block it reliably. DNS-name blackholing sidesteps all of that.
