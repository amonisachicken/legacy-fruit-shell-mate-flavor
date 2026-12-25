#!/usr/bin/env bash
# Optional Compiz layer: install the Compiz profile and make MATE start
# Compiz instead of Marco at the next login. Run as the desktop user.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
export DRY_RUN

[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行 apply-compiz.sh（不要 sudo）。"

if [ "${XDG_SESSION_TYPE:-}" = "wayland" ]; then
  die "Compiz 0.8 只支持 X11；当前是 Wayland 会话。"
fi
require_x11
need_cmd gsettings

for f in /usr/local/bin/gtk-window-decorator /usr/lib/compiz/libmaximizezoom.so /usr/share/compiz/maximizezoom.xml; do
  [ -e "$f" ] || die "Compiz 可选层尚未安装（缺少 $f）；先运行 sudo ./scripts/install-compiz.sh。"
done

SRC="$CONFIG/compiz/compizconfig/Default.ini"
SRC_CFG="$CONFIG/compiz/compizconfig/config"
BAMF_DROPIN_SRC="$CONFIG/compiz/bamfdaemon.service.d/10-wait-for-x.conf"
[ -f "$SRC" ] || die "缺少 $SRC"
[ -f "$SRC_CFG" ] || die "缺少 $SRC_CFG"
[ -f "$BAMF_DROPIN_SRC" ] || die "缺少 $BAMF_DROPIN_SRC"

DEST_DIR="$HOME/.config/compiz/compizconfig"
DEST="$DEST_DIR/Default.ini"
DEST_CFG="$DEST_DIR/config"

backup_if_different() {
  # $1 = source, $2 = destination
  [ -f "$2" ] || return 0
  cmp -s "$1" "$2" && return 0
  local backup="$2.fruit-backup.$(date +%Y%m%d-%H%M%S)"
  run cp -a "$2" "$backup"
  warn "已备份原 Compiz 配置：$backup"
}

log "写入 Compiz 配置（profile = Default）"
backup_if_different "$SRC" "$DEST"
backup_if_different "$SRC_CFG" "$DEST_CFG"
run install -d "$DEST_DIR"
run install -m644 "$SRC" "$DEST"
run install -m644 "$SRC_CFG" "$DEST_CFG"

log "安装 bamfdaemon 用户 drop-in（等待 X / 重试，保证神灯最小化能找到 Dock 图标）"
run install -d "$HOME/.config/systemd/user/bamfdaemon.service.d"
run install -m644 "$BAMF_DROPIN_SRC" \
  "$HOME/.config/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf"
if [ "$DRY_RUN" -eq 0 ]; then
  systemctl --user daemon-reload >/dev/null 2>&1 || true
  systemctl --user reset-failed bamfdaemon >/dev/null 2>&1 || true
  systemctl --user start bamfdaemon >/dev/null 2>&1 || true
  if ! systemctl --user is-active --quiet bamfdaemon; then
    warn "bamfdaemon 未运行：神灯最小化可能缩到鼠标指针；检查 journalctl --user -u bamfdaemon"
  fi
fi

log "让 MATE 会话在下次登录时启动 Compiz"
gset_str org.mate.session.required-components windowmanager compiz

if [ "$DRY_RUN" -eq 0 ]; then
  ok "Compiz 可选层已启用；注销并重新登录后生效。"
  printf '    当前会话窗口管理器：%s\n' "$(gsettings get org.mate.session.required-components windowmanager | tr -d "'")"
  printf '    Compiz profile：%s\n' "$DEST"
  printf '    切回 Marco：gsettings set org.mate.session.required-components windowmanager marco，然后注销重登。\n'
fi
