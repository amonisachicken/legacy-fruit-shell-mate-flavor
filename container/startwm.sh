#!/bin/sh
# xrdp session startup: straight into MATE with its own session bus.
# (Debian's default would go through /etc/X11/Xsession and could pick another DE.)
export LANG="${LANG:-zh_CN.UTF-8}"
export LANGUAGE="${LANGUAGE:-zh_CN:zh}"
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=MATE
export XDG_SESSION_DESKTOP=mate
export DESKTOP_SESSION=mate
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
# Software GL inside the container: marco's compositor works without a GPU.
export LIBGL_ALWAYS_SOFTWARE=1
export GDK_BACKEND=x11

exec dbus-run-session -- mate-session
