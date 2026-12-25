#!/usr/bin/env bash
# install-terminal-wrapper.sh — 安装 CLI 终端包装 /usr/local/bin/macbook-terminal-run。
#
# 默认只安装包装器，不改任何 desktop 条目；--with-desktop 才会扫描
# Terminal=true 的 desktop 条目并在 ~/.local/share/applications 里覆盖。
# 以桌面用户运行（内部按需 sudo），支持 --dry-run。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
WITH_DESKTOP=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --with-desktop) WITH_DESKTOP=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
export DRY_RUN

SRC="$CONFIG/desktop/macbook-terminal-run"
DEST=/usr/local/bin/macbook-terminal-run
need_file "$SRC"
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"

log "安装 $DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] sudo install -Dm755 $SRC $DEST"
else
  if ! sudo -n true 2>/dev/null; then
    if [ -t 0 ]; then sudo -v; else die "需要 sudo 权限，但当前没有终端；请在桌面终端里运行"; fi
  fi
  sudo install -Dm755 "$SRC" "$DEST"
fi

if [ "$WITH_DESKTOP" -eq 1 ]; then
  APPS="$HOME/.local/share/applications"
  log "扫描 Terminal=true 的 desktop 条目（$APPS）"
  mkdir -p "$APPS"
  for src in /usr/share/applications/*.desktop; do
    [ -f "$src" ] || continue
    grep -q '^Terminal=true' "$src" 2>/dev/null || continue
    id="$(basename "$src")"
    case "$id" in
      open-me-in-terminal.desktop|geoclue-where-am-i.desktop) continue ;;
    esac
    orig_exec="$(grep -m1 '^Exec=' "$src" | cut -d= -f2-)"
    [ -n "$orig_exec" ] || continue
    dest="$APPS/$id"
    if [ -e "$dest" ]; then
      mv "$dest" "$dest.bak.$(date +%Y%m%d-%H%M%S)"
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "    [dry-run] $dest: Exec=$DEST $orig_exec; Terminal=false"
      continue
    fi
    sed -e "s|^Exec=.*|Exec=$DEST $orig_exec|" \
        -e 's|^Terminal=true|Terminal=false|' "$src" > "$dest"
    ok "CLI 启动器：$id"
  done
  [ "$DRY_RUN" -eq 0 ] && update-desktop-database "$APPS" >/dev/null 2>&1 || true
else
  ok "已安装包装器；desktop 覆盖默认关闭（需要时加 --with-desktop）"
fi
