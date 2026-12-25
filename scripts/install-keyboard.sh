#!/usr/bin/env bash
# install-keyboard.sh — Apple 键盘映射（keyd + xbindkeys）。
#
#   keyd：F9–F11 音量、左 Command → Ctrl、CapsLock → Ctrl+Alt+Shift+F12
#   xbindkeys：F3 窗口切换（rofi）、F4 Podium 启动台、CapsLock 组合 → fcitx5 中英文切换
#
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
# 非 Apple 键盘的机器不要装：keyd 的 [ids] * 会把所有键盘都抓走。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

KEYD_DEST=/etc/keyd/default.conf
KEYD_SRC="$CONFIG/keyd/default.conf"
XB_SRC="$CONFIG/xbindkeys/xbindkeysrc"
XB_DEST="$HOME/.xbindkeysrc"
AUTOSTART_SRC="$CONFIG/autostart/xbindkeys.desktop"

need_file "$KEYD_SRC"
need_file "$XB_SRC"
need_file "$AUTOSTART_SRC"
need_file "$CONFIG/desktop/fruit-overview"
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

log "安装 keyd / xbindkeys / rofi"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo apt-get install -y --no-install-recommends keyd xbindkeys rofi"
else
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    keyd xbindkeys rofi
fi

log "安装窗口总览触发脚本 /usr/local/bin/fruit-overview"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo install -Dm755 $CONFIG/desktop/fruit-overview /usr/local/bin/fruit-overview"
else
  sudo install -Dm755 "$CONFIG/desktop/fruit-overview" /usr/local/bin/fruit-overview
  sudo rm -f /usr/local/bin/fruit-hotcorner
fi

log "安装 keyd 配置 → $KEYD_DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] install $KEYD_SRC $KEYD_DEST"
else
  sudo install -d -m755 /etc/keyd
  if [ -f "$KEYD_DEST" ] && ! sudo cmp -s "$KEYD_SRC" "$KEYD_DEST"; then
    sudo cp -a "$KEYD_DEST" "$KEYD_DEST.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  sudo install -m644 "$KEYD_SRC" "$KEYD_DEST"
  sudo systemctl enable keyd >/dev/null 2>&1 || true
  if ! sudo systemctl restart keyd; then
    warn "keyd 启动失败：检查 journalctl -u keyd"
  else
    ok "keyd 已启动"
  fi
fi

log "安装 xbindkeys 配置与自启动"
run install -m644 "$XB_SRC" "$XB_DEST"
run install -d "$HOME/.config/autostart"
run install -m644 "$AUTOSTART_SRC" "$HOME/.config/autostart/xbindkeys.desktop"

# 立即拉起 xbindkeys（如果当前有图形会话）
if [ "$DRY_RUN" -eq 0 ] && [ -n "${DISPLAY:-}" ]; then
  if pgrep -x xbindkeys >/dev/null; then
    pkill -x xbindkeys 2>/dev/null || true
    sleep 1
  fi
  mkdir -p "$HOME/.cache"
  nohup xbindkeys >"$HOME/.cache/fruit-shell-xbindkeys.log" 2>&1 &
  sleep 1
  if pgrep -x xbindkeys >/dev/null; then
    ok "xbindkeys 已运行"
  else
    warn "xbindkeys 未能启动：看 $HOME/.cache/fruit-shell-xbindkeys.log"
  fi
fi

ok "键盘映射安装完成（注销重登后 keyd / xbindkeys 自动生效）"
