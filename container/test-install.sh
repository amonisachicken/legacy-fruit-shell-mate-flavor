#!/usr/bin/env bash
# Run scripts/install.sh as the desktop user (pantheon) inside the test container.
# Extra args are passed to install.sh (e.g. --no-apps).
set -euo pipefail
NAME=${CONTAINER_NAME:-debian-mate}
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"

podman cp "$REPO/." "$NAME:/home/pantheon/legacy-fruit-shell-mate-flavor/"
podman exec "$NAME" chown -R pantheon:pantheon /home/pantheon/legacy-fruit-shell-mate-flavor
BUS="$(podman exec "$NAME" cat /tmp/pantheon-bus)"
podman exec "$NAME" su - pantheon -c \
    "export DISPLAY=:99 XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS='$BUS' XDG_CURRENT_DESKTOP=MATE XDG_SESSION_TYPE=x11; cd ~/legacy-fruit-shell-mate-flavor && ./scripts/install.sh $* 2>&1 | tee /tmp/install.log"
