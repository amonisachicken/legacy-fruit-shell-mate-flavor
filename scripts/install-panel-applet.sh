#!/usr/bin/env bash
# Compile and install Fruit Theme Toggle — MATE panel applet (out-process binary),
# the fruit panel layout, and the power menu launcher.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）；脚本内部会调用 sudo。"
need_cmd gcc
need_cmd pkg-config
pkg-config --exists libmatepanelapplet-4.0 || die "缺少 libmatepanelapplet-dev；先运行 install-apps.sh"
pkg-config --exists gtk+-3.0 || die "缺少 libgtk-3-dev"

SRC="$REPO_DIR/panel-applet/src/fruit-theme-toggle.c"
DESCRIPTOR="$REPO_DIR/panel-applet/fruit-theme-toggle.mate-panel-applet"
SERVICE="$REPO_DIR/panel-applet/org.mate.panel.applet.FruitThemeToggleAppletFactory.service"
LAYOUT="$REPO_DIR/configs/mate/fruit.layout"
POWER="$REPO_DIR/configs/mate/fruit-power.desktop"
BUILD="$REPO_DIR/panel-applet/build"
BIN="$BUILD/fruit-theme-toggle-applet"
for f in "$SRC" "$DESCRIPTOR" "$SERVICE" "$LAYOUT" "$POWER"; do
  [ -f "$f" ] || die "缺少 $f"
done

if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限来安装系统级文件"; fi
fi

log "编译 MATE 主题切换小程序（out-process 可执行文件）"
mkdir -p "$BUILD"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] gcc ... -o %s\n' "$BIN"
else
  gcc -O2 -Wall -Wno-deprecated-declarations \
    -o "$BIN" "$SRC" \
    $(pkg-config --cflags --libs libmatepanelapplet-4.0 gtk+-3.0)
fi

# Location= in fruit-theme-toggle.mate-panel-applet must match this path.
APPLET_DIR=/usr/libexec/mate-panel
APPLET_DESCRIPTOR_DIR=/usr/share/mate-panel/applets
LAYOUT_DIR=/usr/share/mate-panel/layouts
APP_DIR=/usr/share/applications
DBUS_SERVICE_DIR=/usr/share/dbus-1/services
log "安装小程序、面板布局与电源菜单"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] sudo install %s -> %s/fruit-theme-toggle-applet\n' "$BIN" "$APPLET_DIR"
  printf '    [dry-run] sudo install %s -> %s/fruit-theme-toggle.mate-panel-applet\n' "$DESCRIPTOR" "$APPLET_DESCRIPTOR_DIR"
  printf '    [dry-run] sudo install %s -> %s/fruit.layout\n' "$LAYOUT" "$LAYOUT_DIR"
  printf '    [dry-run] sudo install %s -> %s/fruit-power.desktop\n' "$POWER" "$APP_DIR"
  printf '    [dry-run] sudo install %s -> %s/org.mate.panel.applet.FruitThemeToggleAppletFactory.service\n' "$SERVICE" "$DBUS_SERVICE_DIR"
else
  sudo install -Dm755 "$BIN" "$APPLET_DIR/fruit-theme-toggle-applet"
  sudo install -Dm644 "$DESCRIPTOR" "$APPLET_DESCRIPTOR_DIR/fruit-theme-toggle.mate-panel-applet"
  sudo install -Dm644 "$LAYOUT" "$LAYOUT_DIR/fruit.layout"
  sudo install -Dm644 "$POWER" "$APP_DIR/fruit-power.desktop"
  sudo install -Dm644 "$SERVICE" "$DBUS_SERVICE_DIR/org.mate.panel.applet.FruitThemeToggleAppletFactory.service"
  sudo update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

if [ "$DRY_RUN" -eq 0 ]; then
  chmod +x "$REPO_DIR/scripts/theme-ctl.sh" "$REPO_DIR/scripts/toggle-theme.sh" \
           "$REPO_DIR/scripts/apply-mate.sh" 2>/dev/null || true
  mkdir -p "$HOME/.config/fruit-shell"
  printf '%s\n' "$REPO_DIR/scripts/theme-ctl.sh" > "$HOME/.config/fruit-shell/theme-ctl.path"
fi

ok "面板小程序已安装（FruitThemeToggleAppletFactory::FruitThemeToggle）"
