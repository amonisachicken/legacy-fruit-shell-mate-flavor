#!/usr/bin/env bash
# Screenshot the running session inside the test container.
#   ./shot.sh [host-path]     (default: ./mate-desktop.png)
set -euo pipefail
NAME=${CONTAINER_NAME:-debian-mate}
OUT=${1:-./mate-desktop.png}
podman exec "$NAME" su - pantheon -c 'export DISPLAY=:99 XDG_RUNTIME_DIR=/run/user/1000; python3 /tmp/shot.py /tmp/_shot.png' >/dev/null
podman cp "$NAME:/tmp/_shot.png" "$OUT"
echo "saved $OUT"
