#!/usr/bin/env bash
# Legacy Fruit Shell — MATE flavor. Main entry point.
#
#   ./scripts/install.sh                 # Light + all components
#   ./scripts/install.sh --dark          # Dark mode
#   ./scripts/install.sh --no-dock --no-fcitx
#   ./scripts/install.sh --compiz        # optional Compiz layer
#   ./scripts/install.sh --keyboard      # 强制安装 Apple 键盘映射（keyd + xbindkeys）
#   ./scripts/install.sh --no-zsh        # 保留现有登录 shell，不装 zsh 配置
#   ./scripts/install.sh --no-nvim --no-maple --no-power --no-dns-lock
#   ./scripts/install.sh --no-gestures   # 不装触摸板三指手势服务
#   ./scripts/install.sh --dry-run
#
# Run as a normal user; calls sudo internally when needed.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

MODE=light
WITH_APPS=1 WITH_THEMES=1 WITH_WALLPAPERS=1
WITH_DOCK=1 WITH_FCITX=1 WITH_APPLY=1 WITH_PLUGIN=1
WITH_COMPIZ=0
WITH_KEYBOARD=""   # 空 = 自动（检测到 Apple 键盘才装）
WITH_ZSH=1
WITH_NVIM=1
WITH_WRAPPER=1 WRAPPER_DESKTOP=0
WITH_POLICIES=1
WITH_MAPLE=1 MAPLE_SOURCE=""
WITH_POWER=1
WITH_DNSLOCK=1
WITH_GESTURES=1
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
    --keyboard) WITH_KEYBOARD=1 ;;
    --no-keyboard) WITH_KEYBOARD=0 ;;
    --no-zsh) WITH_ZSH=0 ;;
    --no-nvim) WITH_NVIM=0 ;;
    --no-terminal-wrapper) WITH_WRAPPER=0 ;;
    --terminal-desktop) WRAPPER_DESKTOP=1 ;;
    --no-browser-policies) WITH_POLICIES=0 ;;
    --no-maple) WITH_MAPLE=0 ;;
    --maple-source) MAPLE_SOURCE="${2:-}"; shift ;;
    --no-power) WITH_POWER=0 ;;
    --no-dns-lock) WITH_DNSLOCK=0 ;;
    --no-gestures) WITH_GESTURES=0 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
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
# Apple 键盘映射（keyd + xbindkeys）：默认仅在检测到 Apple 内置键盘时安装，
# 其它机器可用 --keyboard 强制、--no-keyboard 跳过。
if [ -z "$WITH_KEYBOARD" ]; then
  if has_apple_keyboard; then WITH_KEYBOARD=1; else WITH_KEYBOARD=0; fi
fi
if [ "$WITH_KEYBOARD" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-keyboard.sh" "${args[@]}"
else
  log "未检测到 Apple 键盘，跳过 keyd/xbindkeys 映射（可用 --keyboard 强制）"
fi
if [ "$WITH_GESTURES" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-gestures.sh" "${args[@]}"
else
  log "跳过触摸板手势（--no-gestures）"
fi
if [ "$WITH_ZSH" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-zsh.sh" "${args[@]}"
else
  log "跳过 zsh 配置（--no-zsh）"
fi
if [ "$WITH_NVIM" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-nvim.sh" "${args[@]}"
else
  log "跳过 Neovim 配置（--no-nvim）"
fi
if [ "$WITH_WRAPPER" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  [ "$WRAPPER_DESKTOP" -eq 1 ] && args+=(--with-desktop)
  "$REPO_DIR/scripts/install-terminal-wrapper.sh" "${args[@]}"
else
  log "跳过 terminal wrapper（--no-terminal-wrapper）"
fi
if [ "$WITH_POLICIES" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-browser-policies.sh" "${args[@]}"
else
  log "跳过浏览器策略（--no-browser-policies）"
fi
if [ "$WITH_MAPLE" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  [ -n "$MAPLE_SOURCE" ] && args+=(--source "$MAPLE_SOURCE")
  "$REPO_DIR/scripts/install-maple-font.sh" "${args[@]}"
else
  log "跳过 Maple Mono 字体（--no-maple）"
fi
if [ "$WITH_POWER" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/install-power.sh" "${args[@]}"
else
  log "跳过 TLP/mbpfan（--no-power）"
fi
if [ "$WITH_DNSLOCK" -eq 1 ]; then
  args=(); [ "$DRY_RUN" -eq 1 ] && args+=(--dry-run)
  "$REPO_DIR/scripts/lock-dns.sh" "${args[@]}"
else
  log "跳过 DNS 锁定（--no-dns-lock）"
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
if [ "$WITH_ZSH" -eq 1 ]; then
  printf '    登录 shell：%s\n' "$(getent passwd "$(id -un)" | cut -d: -f7)"
fi
if [ "$WITH_KEYBOARD" -eq 1 ]; then
  printf '    keyd：%s\n' "$(systemctl is-active keyd 2>/dev/null || echo '未运行')"
  printf '    xbindkeys：%s\n' "$(pgrep -x xbindkeys >/dev/null && echo '运行中' || echo '未运行（注销重登后自动启动）')"
fi
if [ "$WITH_GESTURES" -eq 1 ]; then
  printf '    手势服务：%s\n' "$(systemctl is-active fruit-gestures 2>/dev/null || echo '未运行')"
fi
if command -v fcitx5-remote >/dev/null 2>&1; then
  printf '    输入法：%s\n' "$(fcitx5-remote -n 2>/dev/null || echo '未运行')"
fi

ok "完成。注销并重新登录一次，可让 /etc/environment 与所有自启动项完全生效。"
