#!/usr/bin/env bash
# 公共函数。调用方负责 set -euo pipefail。

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="$REPO_DIR/cache"
CONFIG="$REPO_DIR/configs"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

run() {
  if [ "${DRY_RUN:-0}" -eq 1 ]; then
    printf '    [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

need_file() {
  [ -f "$1" ] || die "缺少缓存文件：$1"
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "缺少命令：$1"
}

require_x11() {
  [ -n "${DISPLAY:-}" ] || die "需要图形会话（DISPLAY 未设置）。请在 MATE 桌面里运行，或先 export DISPLAY=:0。"
}

# 一个 gsettings 键。值必须是 GVariant 字面量：
#   字符串：   "'Inter 10'"      数组： "['a','b']"     布尔：true
# 故意不自动加引号 —— 让调用处显式写出字面量，避免重蹈旧版类型参数传反的坑。
gset() { # schema key value
  if [ "${DRY_RUN:-0}" -eq 1 ]; then
    printf '    [dry-run] gsettings set %s %s %s\n' "$1" "$2" "$3"
    return 0
  fi
  gsettings set "$1" "$2" "$3"
}

# 字符串便捷形式：gset_str schema key 'Inter 10'（自动加单引号）
gset_str() { gset "$1" "$2" "'$3'"; }

# 当前会话的登录用户；以 root 运行时取 SUDO_USER。
session_user() {
  if [ "$(id -u)" -eq 0 ]; then
    printf '%s' "${SUDO_USER:-}"
  else
    id -un
  fi
}

# 中文（默认）或英文时钟格式。设 FRUIT_SHELL_CLOCK=en 可切换英文。
clock_format() {
  if [ "${FRUIT_SHELL_CLOCK:-zh}" = "en" ]; then
    printf '%s' '%a %b %d  %H:%M'
  else
    printf '%s' '周%a %m月%d日 %H:%M'
  fi
}

screen_width() {
  xrandr --current 2>/dev/null | awk '/\*/{print $1; exit}' | cut -dx -f1
}

# 当前机器是否有 Apple 内置键盘（MacBook 的 05ac 键盘 / 触控板复合设备）。
has_apple_keyboard() {
  grep -qiE 'Vendor=05ac|Apple Inc\. Apple Internal Keyboard' /proc/bus/input/devices 2>/dev/null
}

# 是否已安装本仓库的 Compiz 可选层（自定义 maxizezoom 插件是其标志）。
has_compiz_layer() {
  [ -e /usr/lib/compiz/libmaximizezoom.so ]
}
