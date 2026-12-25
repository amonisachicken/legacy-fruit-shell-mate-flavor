#!/usr/bin/env bash
# install-power.sh — TLP（电源策略）+ mbpfan（Apple SMC 风扇曲线；仅 Apple 机器）。
#
#   TLP 配置：configs/power/tlp.d/50-fruit-shell.conf → /etc/tlp.d/
#   mbpfan 配置：configs/power/mbpfan.conf → /etc/mbpfan.conf
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

need_file "$CONFIG/power/tlp.d/50-fruit-shell.conf"
NEED_FAN=0
[ -e /sys/devices/platform/applesmc.768 ] || ls /sys/devices/platform/ 2>/dev/null | grep -q '^applesmc' && NEED_FAN=1
if [ "$NEED_FAN" -eq 1 ]; then need_file "$CONFIG/power/mbpfan.conf"; fi

log "安装 TLP$([ "$NEED_FAN" -eq 1 ] && echo ' + mbpfan')"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo apt-get install -y --no-install-recommends tlp$([ "$NEED_FAN" -eq 1 ] && echo ' mbpfan')"
else
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  if dpkg-query -W power-profiles-daemon >/dev/null 2>&1; then
    warn "检测到 power-profiles-daemon；TLP 与它互斥，apt 会自动处理"
  fi
  pkgs=(tlp)
  [ "$NEED_FAN" -eq 1 ] && pkgs+=(mbpfan)
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${pkgs[@]}"
fi

TLP_DEST=/etc/tlp.d/50-fruit-shell.conf
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] install configs/power/tlp.d/50-fruit-shell.conf $TLP_DEST"
else
  sudo install -d -m755 /etc/tlp.d
  if [ -f "$TLP_DEST" ] && ! sudo cmp -s "$CONFIG/power/tlp.d/50-fruit-shell.conf" "$TLP_DEST"; then
    sudo cp -a "$TLP_DEST" "$TLP_DEST.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  sudo install -m644 "$CONFIG/power/tlp.d/50-fruit-shell.conf" "$TLP_DEST"
  sudo systemctl enable tlp >/dev/null 2>&1 || true
  sudo systemctl restart tlp || warn "tlp 启动失败"
  systemctl is-active --quiet tlp && ok "tlp active" || warn "tlp 未运行"
fi

if [ "$NEED_FAN" -eq 1 ]; then
  FAN_DEST=/etc/mbpfan.conf
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] install configs/power/mbpfan.conf $FAN_DEST"
  else
    if [ -f "$FAN_DEST" ] && ! sudo cmp -s "$CONFIG/power/mbpfan.conf" "$FAN_DEST"; then
      sudo cp -a "$FAN_DEST" "$FAN_DEST.bak.$(date +%Y%m%d-%H%M%S)"
    fi
    sudo install -m644 "$CONFIG/power/mbpfan.conf" "$FAN_DEST"
    sudo systemctl enable mbpfan >/dev/null 2>&1 || true
    sudo systemctl restart mbpfan || warn "mbpfan 启动失败"
    systemctl is-active --quiet mbpfan && ok "mbpfan active" || warn "mbpfan 未运行"
  fi
else
  log "未检测到 applesmc，跳过 mbpfan（非 Apple 机器）"
fi

ok "电源/风扇配置完成"
