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

# Chromium 新 profile 默认：关闭“使用系统标题栏和边框”，并使用 GTK 外观。
#   browser.custom_chrome_frame = true
#   extensions.theme.system_theme = 1  (0=Classic, 1=GTK, 2=Qt)
# master_preferences 只在首次创建 profile 时生效；已有 profile 不自动改。
MASTER_PREFS=/etc/chromium/master_preferences
PREF_FRAGMENT="$CONFIG/chromium/master-preferences.json"
if [ -f "$MASTER_PREFS" ] && [ -f "$PREF_FRAGMENT" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 合并 $PREF_FRAGMENT 到 $MASTER_PREFS（custom_chrome_frame=true / system_theme=1）"
  else
    need_cmd python3
    python3 - "$MASTER_PREFS" "$PREF_FRAGMENT" <<'PY'
import json
import os
import sys

master_path, fragment_path = sys.argv[1], sys.argv[2]
with open(master_path, encoding="utf-8") as f:
    master = json.load(f)
with open(fragment_path, encoding="utf-8") as f:
    fragment = json.load(f)

def merge(dst, src):
    for key, value in src.items():
        if isinstance(value, dict) and isinstance(dst.get(key), dict):
            merge(dst[key], value)
        else:
            dst[key] = value

merge(master, fragment)
tmp = master_path + ".fruit-tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(master, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.chmod(tmp, 0o644)
os.replace(tmp, master_path)
PY
    ok "Chromium 默认偏好：关闭“使用系统标题栏和边框”、外观使用 GTK（新 profile）"
  fi
else
  warn "未找到 /etc/chromium/master_preferences 或偏好片段，跳过 Chromium 标题栏默认值"
fi
