#!/usr/bin/env bash
# 安装 Chromium wrapper：避免 appmenu-gtk-module 在 Chromium 中重复加载导致段错误。
#
# 参照 legacy-macbook-revived-project 的解决方案：
#   * 普通 GTK 应用继续从 ~/.config/gtk-3.0/settings.ini 加载 appmenu-gtk-module；
#   * Chromium 改用私有 XDG_CONFIG_HOME（不含 settings.ini），只通过 GTK_MODULES 加载一次；
#   * 保留用户正常的 ~/.config/chromium profile；
#   * 桌面项指向 /usr/local/bin/chromium。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行：$0"

if [ ! -x /usr/bin/chromium ]; then
  warn "未找到 /usr/bin/chromium，跳过 Chromium wrapper（安装 Chromium 后可重新运行本脚本）"
  exit 0
fi

log "安装 Chromium wrapper（GTK 全局菜单兼容）"
run install -Dm755 "$CONFIG/apps/chromium-wrapper" /usr/local/bin/chromium
run install -Dm644 "$CONFIG/apps/chromium.desktop" \
  /usr/local/share/applications/chromium.desktop
if [ "$DRY_RUN" -eq 0 ]; then
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/local/share/applications >/dev/null 2>&1 || true
  fi
  ok "Chromium wrapper 已安装（/usr/local/bin/chromium）"
fi
