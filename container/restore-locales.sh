#!/bin/bash
# debian:trixie-slim strips /usr/share/locale through dpkg's path-exclude, so a
# Chinese desktop would come up in English. Drop the rule and re-extract the
# translations of every installed package.
set -eux

sed -i '/^path-exclude \/usr\/share\/locale\/\*/d' /etc/dpkg/dpkg.cfg.d/docker

pkgs=""
for p in $(dpkg-query -W -f='${Package}\n'); do
    dpkg -L "$p" 2>/dev/null > /tmp/pkg-files.txt || true
    if grep -q '^/usr/share/locale/' /tmp/pkg-files.txt; then
        pkgs="$pkgs $p"
    fi
done
rm -f /tmp/pkg-files.txt
echo "packages with translations:$pkgs"

apt-get update -q
apt-get install -y --reinstall $pkgs
rm -rf /var/lib/apt/lists/*
