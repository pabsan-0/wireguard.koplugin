#!/bin/sh
DIR="$(cd "$(dirname "$0")" && pwd)"
killall wireproxy 2>/dev/null
nohup "$DIR/wireproxy" -c "$DIR/wp.conf" > "$DIR/wireproxy.log" 2>&1 &
