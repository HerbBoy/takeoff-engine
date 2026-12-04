#!/bin/sh
set -eu
# Linux may create down tunnel devices even in a Docker --network none namespace.
test -r /sys/class/net/lo/flags
for path in /sys/class/net/*/flags; do
    flags=$(cat "$path")
    if [ "$((flags & 1))" -ne 0 ] && [ "$((flags & 8))" -eq 0 ]; then
        echo 'takeoff-engine (fork of OpenTakeoff) needs an isolated network namespace. Use docker run --network none.' >&2
        exit 1
    fi
done
exec python /opt/opentakeoff/headless/run.py "$@"
