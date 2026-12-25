#!/bin/bash
# Runs INSIDE the container as root: start Xvfb and a MATE session as pantheon.
set -e
export DISPLAY=:99
export XDG_RUNTIME_DIR=/run/user/1000

if ! pgrep -f "^Xvfb :99 " >/dev/null; then
    nohup Xvfb :99 -screen 0 1440x900x24 -ac >/tmp/xvfb99.log 2>&1 &
    sleep 2
fi

# clean previous session for this test user
pkill -u pantheon -x mate-session 2>/dev/null || true
pkill -u pantheon -x mate-panel 2>/dev/null || true
pkill -u pantheon -x marco 2>/dev/null || true
pkill -u pantheon -x compiz 2>/dev/null || true
pkill -u pantheon -x gtk-window-deco 2>/dev/null || true
# Wait for the old session and window manager to actually disappear before
# starting the new one, otherwise the new session can race the old Compiz and
# fall back to Marco.
for _ in 1 2 3 4 5 6 7 8 9 10; do
    if ! pgrep -u pantheon -x mate-session >/dev/null &&
       ! pgrep -u pantheon -x compiz >/dev/null &&
       ! pgrep -u pantheon -x gtk-window-deco >/dev/null; then
        break
    fi
    sleep 0.5
done
sleep 0.5

su - pantheon -c 'export DISPLAY=:99 XDG_RUNTIME_DIR=/run/user/1000 XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=MATE; eval $(dbus-launch --sh-syntax); echo "$DBUS_SESSION_BUS_ADDRESS" > /tmp/pantheon-bus; chmod 644 /tmp/pantheon-bus; nohup mate-session > /tmp/pantheon-mate.log 2>&1 &'
sleep 6
echo "mate-session pid: $(pgrep -u pantheon -x mate-session | head -1)"
echo "bus: $(cat /tmp/pantheon-bus)"
