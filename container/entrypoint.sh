#!/bin/bash
# PID 1 for the MATE test container: no systemd, just dbus + the xrdp daemons.
set -u

mkdir -p /run/xrdp /run/dbus /run/user/1000
chown 1000:1000 /run/user/1000
chmod 700 /run/user/1000

# A session bus is created by dbus-run-session / mate-session itself; the system
# bus only keeps polkit/atspi clients quiet.
if [ ! -S /run/dbus/system_bus_socket ]; then
    dbus-daemon --system --fork >/dev/null 2>&1 || true
fi

if [ -x /usr/sbin/xrdp-sesman ] && [ -x /usr/sbin/xrdp ]; then
    /usr/sbin/xrdp-sesman -n &
    /usr/sbin/xrdp -n &
    trap 'kill %1 %2 2>/dev/null; exit 0' TERM INT
else
    # Nothing to serve: stay up so `podman exec` can drive Xvfb.
    trap 'exit 0' TERM INT
    sleep infinity &
fi
wait
