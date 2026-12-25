#!/usr/bin/env bash
# Build the Debian 13 + MATE test image.
set -euo pipefail
cd "$(dirname "$0")"
podman build --network=host -t localhost/debian-mate-fruit:latest -f Containerfile .
