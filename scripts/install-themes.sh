#!/usr/bin/env bash
# Install EasySur GTK + Metacity/Marco themes (MATE) and WhiteSur icons.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

CACHE_DIR=${LEGACY_FRUIT_CACHE:-/var/cache/legacy-fruit-shell}

# ─── EasySur v1.2.0 (MATE + Cinnamon + GTK 3/4 + Metacity 1+3) ──────
EASY_URL="https://github.com/amonisachicken/easysur-gtk-theme/releases/download/v1.2.0/EasySur-v1.2.0-themes.tar.xz"
EASY_SHA="506ec6cd436402a1587a4b2dcc657a04034d90d6b3c27d6bbdb88c5cb712bd2b"
EASY_ARCHIVE="$CACHE_DIR/EasySur-v1.2.0-themes.tar.xz"

# WhiteSur-icon-theme (GPL-3.0, Vinceliuice) — light / dark variants
WHITE_URL="https://codeload.github.com/vinceliuice/WhiteSur-icon-theme/tar.gz/refs/tags/2026-09-10"
WHITE_SHA="406c9cd59705583f1754b0eaca96cc48bafda042b88ef143f16d8ae1820ecd95"
WHITE_ARCHIVE="$CACHE_DIR/WhiteSur-icon-theme-2026-09-10.tar.gz"

THEME_DEST=/usr/share/themes
ICON_DEST=/usr/share/icons

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行：$0"
need_cmd curl sha256sum

download() { # url dest sha
  local url="$1" dest="$2" sha="$3"
  if [ -f "$dest" ] && printf '%s  %s\n' "$sha" "$dest" | sha256sum -c --status; then
    return 0
  fi
  run install -d "$(dirname "$dest")"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] curl %s -> %s\n' "$url" "$dest"
    return 0
  fi
  log "下载 $(basename "$dest")"
  curl -fsSL --retry 3 --connect-timeout 20 -o "$dest.part" "$url"
  printf '%s  %s\n' "$sha" "$dest.part" | sha256sum -c --status || die "校验失败：$url"
  mv "$dest.part" "$dest"
}

download "$EASY_URL" "$EASY_ARCHIVE" "$EASY_SHA"
download "$WHITE_URL" "$WHITE_ARCHIVE" "$WHITE_SHA"

log "EasySur v1.2.0 → $THEME_DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] tar -xJf %s -C %s\n' "$EASY_ARCHIVE" "$THEME_DEST"
else
  install -d "$THEME_DEST"
  tar -xJf "$EASY_ARCHIVE" -C "$THEME_DEST"
fi

log "WhiteSur 图标 → $ICON_DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] WhiteSur install.sh -d $ICON_DEST"
else
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  tar -xzf "$WHITE_ARCHIVE" -C "$tmp"
  ( cd "$tmp"/WhiteSur-icon-theme-* && ./install.sh -d "$ICON_DEST" )
  rm -rf "$tmp"
  trap - EXIT
fi

# ─── 面板苹果菜单图标（固定路径，供 fruit.layout 的 custom-icon 使用）─
log "固定 start-here 图标路径"
if [ "$DRY_RUN" -eq 0 ]; then
  START_ICON=""
  for cand in \
      "$ICON_DEST/WhiteSur-light/places/scalable/start-here.svg" \
      "$ICON_DEST/WhiteSur/places/scalable/start-here.svg" \
      "$ICON_DEST/WhiteSur-dark/places/scalable/start-here.svg"; do
    [ -f "$cand" ] && { START_ICON="$cand"; break; }
  done
  if [ -n "$START_ICON" ]; then
    install -d "$ICON_DEST/hicolor/scalable/apps"
    ln -sf "$START_ICON" "$ICON_DEST/hicolor/scalable/apps/fruit-start.svg"
    ok "面板菜单图标：$START_ICON"
  else
    warn "未找到 WhiteSur 的 start-here.svg；面板苹果图标会缺失"
  fi
fi

# ─── MATE 控制中心图标（齿轮）────────────────────────────────────
log "安装 MATE 控制中心图标覆盖"
if [ "$DRY_RUN" -eq 0 ]; then
  for theme in "$ICON_DEST"/WhiteSur*; do
    [ -d "$theme" ] || continue
    install -Dm644 "$CONFIG/icons/org.mate.control-center.svg" \
      "$theme/apps/scalable/org.mate.control-center.svg"
    install -Dm644 "$CONFIG/icons/org.mate.control-center.svg" \
      "$theme/preferences/32/org.mate.control-center.svg"
    gtk-update-icon-cache -f -t "$theme" >/dev/null 2>&1 || true
  done
fi

if [ "$DRY_RUN" -eq 0 ]; then
  [ -f "$THEME_DEST/EasySur-Light/metacity-1/metacity-theme-1.xml" ] \
    || die "EasySur-Light 安装失败（缺少 metacity 主题文件）"
  [ -f "$ICON_DEST/WhiteSur-light/index.theme" ] || die "WhiteSur-light 安装失败"
  ok "EasySur (GTK+Metacity) / WhiteSur 已安装"
else
  ok "dry-run 结束"
fi
