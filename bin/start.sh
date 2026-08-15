#!/bin/sh
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$DIR")"

# Start only if not already running.
if ! pidof wireproxy > /dev/null 2>&1; then
    setsid "$ROOT/wireproxy" -c "$ROOT/wp.conf" > "$ROOT/wireproxy.log" 2>&1 &
fi
