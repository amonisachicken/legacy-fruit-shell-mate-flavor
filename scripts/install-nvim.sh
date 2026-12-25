#!/usr/bin/env bash
# install-nvim.sh — Neovim 配置 + 离线 Lazy 插件树（移植自项目 XFCE 线）。
#
#   * 配置：configs/nvim/ → ~/.config/nvim（已有则备份为 .bak.<ts>）
#   * 插件：cache/nvim-lazy/lazy.tar.zst → ~/.local/share/nvim（校验 SHA256，7 个插件）
#   * 可用 --no-cache 跳过插件树（首次启动联网 sync）
#
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
WITH_CACHE=1
CACHE_TAR=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-cache) WITH_CACHE=0 ;;
    --cache) CACHE_TAR="${2:-}"; shift ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

CONF_SRC="$CONFIG/nvim"
[ -d "$CONF_SRC" ] || die "缺少 $CONF_SRC"
[ -n "$CACHE_TAR" ] || CACHE_TAR="$REPO_DIR/cache/nvim-lazy/lazy.tar.zst"
SHA_FILE="$CACHE_TAR.sha256"
[ -f "$SHA_FILE" ] || SHA_FILE="$REPO_DIR/cache/nvim-lazy/lazy.tar.zst.sha256"
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

if ! command -v nvim >/dev/null 2>&1; then
  log "安装 neovim + zstd"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] sudo apt-get install -y --no-install-recommends neovim zstd"
  else
    sudo apt-get update -qq
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends neovim zstd
  fi
fi

CONF_DEST="$HOME/.config/nvim"
DATA_ROOT="$HOME/.local/share/nvim"
LAZY_DEST="$DATA_ROOT/lazy"
TS="$(date +%Y%m%d-%H%M%S)"

if [ -e "$CONF_DEST" ]; then
  log "备份现有 nvim 配置 -> $CONF_DEST.bak.$TS"
  run mv "$CONF_DEST" "$CONF_DEST.bak.$TS"
fi
log "注入 nvim 配置到 $CONF_DEST"
run install -d "$CONF_DEST"
run cp -a "$CONF_SRC/." "$CONF_DEST/"

if [ "$WITH_CACHE" -eq 1 ] && [ -f "$CACHE_TAR" ]; then
  [ -f "$SHA_FILE" ] || die "缺少 $SHA_FILE（离线缓存校验）"
  EXPECTED="$(tr -d '[:space:]' < "$SHA_FILE")"
  ACTUAL="$(sha256sum "$CACHE_TAR" | awk '{print $1}')"
  [ "$EXPECTED" = "$ACTUAL" ] || die "lazy.tar.zst SHA256 不匹配（期望 $EXPECTED，实际 $ACTUAL）"
  ok "lazy.tar.zst SHA256：$ACTUAL"
  if [ -e "$LAZY_DEST" ]; then
    run mv "$LAZY_DEST" "$LAZY_DEST.bak.$TS"
  fi
  log "解出离线 Lazy 插件树（7 个插件）"
  run install -d "$DATA_ROOT"
  run tar --zstd -xf "$CACHE_TAR" -C "$DATA_ROOT"
elif [ "$WITH_CACHE" -eq 1 ]; then
  warn "未找到离线插件树 $CACHE_TAR；首次 nvim 启动会尝试联网 sync"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
  exit 0
fi

log "验收：插件数 / checkhealth"
COUNT="$(nvim --headless "+lua print('PLUGINS=' .. #require('lazy').plugins())" +qa 2>&1 | tee /tmp/nvim-check.log | grep -o 'PLUGINS=[0-9]*' | tail -1 || true)"
echo "${COUNT:-PLUGINS=0}"
if [ "${COUNT:-}" != "PLUGINS=7" ]; then
  warn "插件数不是 7；输出："
  tail -40 /tmp/nvim-check.log
  warn "如只是首次联网下载，可重复打开 nvim 等 Lazy 同步完成。"
  exit 1
fi
nvim --headless "+checkhealth" +qa > /tmp/nvim-health.log 2>&1 || true
if grep -qiE 'E5108|Error detected|module .* not found' /tmp/nvim-health.log; then
  warn "checkhealth 发现错误："
  tail -40 /tmp/nvim-health.log
  exit 1
fi
ok "Neovim 配置 + Lazy 插件树就绪（7 个插件；checkhealth 无致命错误）"
