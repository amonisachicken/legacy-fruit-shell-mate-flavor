#!/usr/bin/env bash
# lock-dns.sh — 全局 DNS 锁定为 180.76.76.76 + 8.8.8.8。
#
#   * NetworkManager dns=none / rc-manager=unmanaged（下次启动生效）
#   * /etc/resolv.conf 写静态 nameserver，并 chattr +i 锁定
# 以桌面用户运行（内部按需 sudo）；--dry-run / --revert。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
REVERT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --revert) REVERT=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

RESOLV_SRC="$CONFIG/dns/resolv.conf"
NM_SRC="$CONFIG/dns/NetworkManager/90-dns-lock.conf"
RESOLV=/etc/resolv.conf
NM_DEST=/etc/NetworkManager/conf.d/90-dns-lock.conf
need_file "$RESOLV_SRC"; need_file "$NM_SRC"

if [ "$REVERT" -eq 1 ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] chattr -i $RESOLV；恢复最近备份；删除 $NM_DEST"
    exit 0
  fi
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  sudo chattr -i "$RESOLV" 2>/dev/null || true
  latest="$(ls -1t "$RESOLV".bak.dns-lock.* 2>/dev/null | head -1 || true)"
  [ -n "$latest" ] && sudo cp -a "$latest" "$RESOLV" || die "找不到备份 $RESOLV.bak.dns-lock.*"
  sudo rm -f "$NM_DEST"
  ok "已恢复；NetworkManager 配置在下次重启后恢复默认"
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  log "将写入 $NM_DEST："; cat "$NM_SRC"
  log "将写入 $RESOLV 并 chattr +i："; cat "$RESOLV_SRC"
  exit 0
fi
if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
fi

backup="$RESOLV.bak.dns-lock.$(date +%Y%m%d-%H%M%S)"
sudo chattr -i "$RESOLV" 2>/dev/null || true
sudo cp -a "$RESOLV" "$backup"
log "已备份 $backup"
sudo install -Dm644 "$NM_SRC" "$NM_DEST"
sudo rm -f "$RESOLV"
sudo install -Dm644 "$RESOLV_SRC" "$RESOLV"
sudo chattr +i "$RESOLV"
ok "DNS 已锁定：180.76.76.76, 8.8.8.8"
lsattr "$RESOLV" 2>/dev/null || true
echo "  注意：NetworkManager 的 dns=none 在下次启动/重启 NM 后完全生效。"
