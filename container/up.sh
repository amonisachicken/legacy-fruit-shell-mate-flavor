#!/usr/bin/env bash
# Create/recreate the MATE test container, stage the repo and start a session.
#
#   ./up.sh
# Optional local caches (to avoid slow GitHub downloads in tests):
#   EASYSUR_TAR=...  WHITESUR_TAR=...  PODIUM_TAR=...  PLANK_RELOADED_DEB=...
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
NAME=${CONTAINER_NAME:-debian-mate}
IMAGE=${IMAGE:-localhost/debian-mate-fruit:latest}
PORT=${PORT:-13393}

say() { printf '\033[1;34m[up]\033[0m %s\n' "$*"; }

say "recreating $NAME from $IMAGE"
podman rm -f "$NAME" >/dev/null 2>&1 || true
podman run -d --name "$NAME" --hostname "$NAME" --shm-size 1g \
    -p "127.0.0.1:$PORT:3389" "$IMAGE" >/dev/null
sleep 3

say "staging repo"
podman exec "$NAME" mkdir -p /home/pantheon/legacy-fruit-shell-mate-flavor
podman cp "$REPO/." "$NAME:/home/pantheon/legacy-fruit-shell-mate-flavor/"
podman exec "$NAME" chown -R pantheon:pantheon /home/pantheon/legacy-fruit-shell-mate-flavor

seed() { # host-file container-dest
    if [ -n "${1:-}" ] && [ -f "$1" ]; then
        say "seed $(basename "$1")"
        podman cp "$1" "$NAME:$2"
    fi
}
# EasySur / WhiteSur are looked up in /var/cache/legacy-fruit-shell
podman exec "$NAME" mkdir -p /var/cache/legacy-fruit-shell /home/pantheon/.cache/legacy-fruit-shell /home/pantheon/.cache/legacy-fruit-shell/plank-reloaded
seed "${EASYSUR_TAR:-}" "/var/cache/legacy-fruit-shell/EasySur-v1.2.1-themes.tar.xz"
seed "${WHITESUR_TAR:-}" "/var/cache/legacy-fruit-shell/WhiteSur-icon-theme-2026-09-10.tar.gz"
seed "${PODIUM_TAR:-}" "/home/pantheon/.cache/legacy-fruit-shell/podium-x11-x86_64-linux.tar.gz"
seed "${PLANK_RELOADED_DEB:-}" "/home/pantheon/.cache/legacy-fruit-shell/plank-reloaded/plank-reloaded-debian_0.11.179-1_amd64.deb"
podman exec "$NAME" bash -c 'chown -R pantheon:pantheon /home/pantheon/.cache 2>/dev/null || true; chmod 644 /var/cache/legacy-fruit-shell/* 2>/dev/null || true'

podman cp "$HERE/shot.py" "$NAME:/tmp/shot.py"
podman cp "$HERE/start-session.sh" "$NAME:/tmp/start-session.sh"
podman exec "$NAME" bash /tmp/start-session.sh

say "ready: RDP 127.0.0.1:$PORT (pantheon / mate)"
say "install: $HERE/test-install.sh [--no-apps ...]"
say "shot:    $HERE/shot.sh /tmp/mate.png"
