#!/usr/bin/env bash
# install-compiz-gestures.sh — Compiz 可选层的触摸板三指手势
# （上滑打开窗口总览 / 下滑退出）。
#
#   安装 systemd 系统服务 fruit-gestures：以桌面用户身份（补充 input 组）读取
#   触摸板 bcm5974 的 libinput 手势；上滑发送 F3，下滑在 Scale 激活时发送 Escape。
#   Compiz 可选层未安装 / Compiz 未运行时手势无任何效果。
#
# 属于 Compiz 可选层；以桌面用户运行（内部按需 sudo），支持 --dry-run / --uninstall。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
UNINSTALL=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

DAEMON_SRC="$CONFIG/compiz/fruit-gestures"
UNIT_SRC="$CONFIG/compiz/fruit-gestures.service"
DAEMON_DEST=/usr/local/bin/fruit-gestures
UNIT_DEST=/etc/systemd/system/fruit-gestures.service
SERVICE=fruit-gestures.service

need_file "$DAEMON_SRC"
need_file "$UNIT_SRC"
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

if [ "$UNINSTALL" -eq 1 ]; then
  log "卸载触摸板手势服务"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] systemctl disable --now $SERVICE"
    echo "    [dry-run] rm -f $UNIT_DEST $DAEMON_DEST"
  else
    sudo systemctl disable --now "$SERVICE" >/dev/null 2>&1 || true
    sudo rm -f "$UNIT_DEST" "$DAEMON_DEST"
    sudo systemctl daemon-reload
    ok "手势服务已卸载"
  fi
  exit 0
fi

if [ "$DRY_RUN" -eq 0 ]; then
  has_compiz_layer || die "Compiz 可选层尚未安装；先运行 sudo ./scripts/install-compiz.sh"
fi

USER_NAME="$(id -un)"
DISPLAY_NAME="${DISPLAY:-:0}"
XAUTH="${XAUTHORITY:-$HOME/.Xauthority}"

log "安装触摸板手势依赖"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo apt-get install -y --no-install-recommends python3 xdotool libinput-tools"
else
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    python3 xdotool libinput-tools
fi

log "安装手势守护脚本 → $DAEMON_DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo install -Dm755 $DAEMON_SRC $DAEMON_DEST"
else
  sudo install -Dm755 "$DAEMON_SRC" "$DAEMON_DEST"
fi

log "安装 systemd 服务 → $UNIT_DEST（User=$USER_NAME, DISPLAY=$DISPLAY_NAME）"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sed @USER@/@DISPLAY@/@XAUTHORITY@ → $UNIT_DEST"
else
  tmp_unit="$(mktemp)"
  trap 'rm -f "$tmp_unit"' EXIT
  sed -e "s|@USER@|$USER_NAME|g" \
      -e "s|@DISPLAY@|$DISPLAY_NAME|g" \
      -e "s|@XAUTHORITY@|$XAUTH|g" "$UNIT_SRC" > "$tmp_unit"
  if [ -f "$UNIT_DEST" ] && ! sudo cmp -s "$tmp_unit" "$UNIT_DEST"; then
    sudo cp -a "$UNIT_DEST" "$UNIT_DEST.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  sudo install -m644 "$tmp_unit" "$UNIT_DEST"
  sudo systemctl daemon-reload
  sudo systemctl enable "$SERVICE" >/dev/null 2>&1 || true
  if ! sudo systemctl restart "$SERVICE"; then
    warn "fruit-gestures 启动失败：检查 journalctl -u fruit-gestures"
  else
    sleep 1
    if systemctl is-active --quiet "$SERVICE"; then
      ok "fruit-gestures 已运行"
    else
      warn "fruit-gestures 未运行：journalctl -u fruit-gestures"
    fi
  fi
fi

ok "触摸板手势安装完成（三指上滑打开窗口总览，三指下滑退出）"
