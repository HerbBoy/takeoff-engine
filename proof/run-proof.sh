#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
base="takeoff-proof-$$"
network="$base-bridge"
image="takeoff-fork-wip:proof"

cleanup() {
    docker rm -f "$base-none" "$base-trace" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

set -x
docker build --platform linux/amd64 --target proof --progress plain -t "$image" . >proof/build.log 2>&1
docker image inspect -f '{{.Id}} {{.Size}}' "$image" >proof/image.log

docker run --name "$base-none" --network none --memory 1536m --cpus 2 \
    --cap-drop ALL --security-opt no-new-privileges \
    --entrypoint /usr/bin/tini "$image" -- timeout 420 node mcp/headless-proof.mjs 2>&1 | tee proof/none.log

# A real bridge supplies a non-loopback interface but has no public route.
# The observation run bypasses only the entrypoint's topology check.
docker network create --internal "$network" >/dev/null
status=0
docker run --name "$base-trace" --network "$network" --memory 1536m --cpus 2 \
    --cap-drop ALL --cap-add SYS_PTRACE --security-opt no-new-privileges \
    --entrypoint /usr/bin/tini "$image" -- timeout 420 \
    strace -f -tt -s 0 -yy -e trace=%network -o /tmp/network.trace \
    node mcp/headless-proof.mjs --trace-run >proof/recorded.log 2>&1 || status=$?
docker cp "$base-trace:/tmp/network.trace" proof/recorded.strace
cat proof/recorded.log
test "$status" -eq 0

# Capture external destinations even if connect/send failed. Connected writes
# use the peer established by connect, which is also traced.
awk '
    /(connect|sendto|sendmsg|sendmmsg)\(/ && /sa_family=AF_INET/ {
        count = split($0, destinations, "sa_family=AF_INET")
        for (i = 2; i <= count; ++i) {
            if (destinations[i] ~ /^, sin_port=htons\(8765\), sin_addr=inet_addr\("127\.0\.0\.1"\)/) {
                ++loopback
            } else {
                print
                ++external
            }
        }
    }
    END {
        printf "Loopback HTTP destination calls: %d\nNon-app IP destination calls: %d\n", loopback, external
        if (!loopback || external) exit 1
    }
' proof/recorded.strace | tee proof/destinations.log
