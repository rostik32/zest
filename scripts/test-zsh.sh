#!/bin/bash
# Runs the zsh integration test (Tests/zsh/integration.zsh) against `zest serve`.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
swift build --product zest >/dev/null
bin=$(swift build --show-bin-path)
# Unix socket paths are limited to 104 bytes, so use a short folder.
dir=$(mktemp -d /tmp/zest-test.XXXXXX)
socket="$dir/s"
ZEST_RESOURCES="$root" "$bin/zest" serve --socket "$socket" > "$dir/server.log" 2>&1 &
server=$!
# A second server with the settings that are off by default.
ZEST_RESOURCES="$root" "$bin/zest" serve --socket "$dir/s2" --tab-cycles --history-search > "$dir/server2.log" 2>&1 &
server2=$!
trap 'kill $server $server2 2>/dev/null; rm -rf "$dir"' EXIT
for _ in $(seq 50); do [ -S "$socket" ] && [ -S "$dir/s2" ] && break; sleep 0.1; done
zsh -f "$root/Tests/zsh/integration.zsh" "$bin/zest" "$socket" "$root"
