#!/usr/bin/env bash
# Legacy Fruit Shell — MATE flavor. Main entry point.
#
#   ./scripts/install.sh                 # Light + all components
#   ./scripts/install.sh --dark          # Dark mode
#   ./scripts/install.sh --no-dock --no-fcitx
#   ./scripts/install.sh --compiz        # optional Compiz layer
#   ./scripts/install.sh --dry-run
#
# Run as a normal user; calls sudo internally when needed.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

MODE=light
WITH_APPS=1 WITH_THEMES=1 WITH_WALLPAPERS=1
WITH_DOCK=1 WITH_FCITX=1 WITH_APPLY=1 WITH_PLUGIN=1
WITH_COMPIZ=0
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --light) MODE=light ;;
    --dark) MODE=dark ;;
    --no-apps) WITH_APPS=0 ;;
    --no-themes) WITH_THEMES=0 ;;
    --no-wallpapers) WITH_WALLPAPERS=0 ;;
    --no-dock) WITH_DOCK=0 ;;
    --no-panel-plugin) WITH_PLUGIN=0 ;;
    --no-fcitx) WITH_FCITX=0 ;;
    --no-apply) WITH_APPLY=0 ;;
    --compiz) WITH_COMPIZ=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

[ "$(id -u)" -ne 0 ] || die "请以普通用户运行（不要 sudo），安装器内部会按需调用 sudo。"
if [ -z "${DISPLAY:-}" ]; then
  warn "当前 shell 没有 DISPLAY；将跳过 Dock / 输入法 / 外观应用"
  WITH_DOCK=0 WITH_FCITX=0 WITH_APPLY=0
fi

log "检查 sudo"
if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
fi

if [ "$WITH_APPS" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  sudo "$REPO_DIR/scripts/install-apps.sh" "${args[@]}"
fi
if [ "$WITH_COMPIZ" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  sudo "$REPO_DIR/scripts/install-compiz.sh" "${args[@]}"
fi
if [ "$WITH_THEMES" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  sudo "$REPO_DIR/scripts/install-themes.sh" "${args[@]}"
fi
if [ "$WITH_WALLPAPERS" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  sudo "$REPO_DIR/scripts/install-wallpapers.sh" "${args[@]}"
fi
if [ "$WITH_PLUGIN" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-panel-applet.sh" "${args[@]}"
fi
if [ "$DRY_RUN" -eq 1 ] || [ -x /usr/bin/chromium ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  sudo "$REPO_DIR/scripts/install-chromium-wrapper.sh" "${args[@]}"
fi
if [ "$WITH_DOCK" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-dock.sh" "${args[@]}"
fi
if [ "$WITH_FCITX" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-fcitx5.sh" "${args[@]}"
fi
if [ "$WITH_APPLY" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then
  "$REPO_DIR/scripts/apply-mate.sh" --mode "$MODE"
  if [ "$WITH_COMPIZ" -eq 1 ]; then
    "$REPO_DIR/scripts/apply-compiz.sh"
  fi
fi
if [ "$WITH_COMPIZ" -eq 1 ] && [ "$WITH_APPLY" -eq 0 ]; then
  warn "Compiz 层已安装但尚未启用（--no-apply 或没有 DISPLAY）；稍后运行 ./scripts/apply-compiz.sh"
fi

log "验收"
printf '    主题：%s\n' "$(gsettings get org.mate.interface gtk-theme | tr -d "'")"
printf '    图标：%s\n' "$(gsettings get org.mate.interface icon-theme | tr -d "'")"
printf '    窗口按钮：%s\n' "$(gsettings get org.mate.Marco.general button-layout)"
printf '    会话窗口管理器：%s\n' "$(gsettings get org.mate.session.required-components windowmanager | tr -d "'")"
printf '    面板：%s\n' "$(command -v mate-panel >/dev/null && echo '就绪' || echo '未安装')"
if command -v fcitx5-remote >/dev/null 2>&1; then
  printf '    输入法：%s\n' "$(fcitx5-remote -n 2>/dev/null || echo '未运行')"
fi

ok "完成。注销并重新登录一次，可让 /etc/environment 与所有自启动项完全生效。"
