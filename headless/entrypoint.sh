#!/bin/sh
set -eu
if [ /sys/class/net/lo != "$(printf '%s\n' /sys/class/net/*)" ]; then
    echo 'OpenTakeoff needs an isolated network namespace. Use docker run --network none.' >&2
    exit 1
fi
exec python /opt/opentakeoff/headless/run.py "$@"
