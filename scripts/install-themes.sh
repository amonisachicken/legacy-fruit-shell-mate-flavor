#!/usr/bin/env bash
# Install EasySur GTK + Metacity/Marco themes (MATE) and WhiteSur icons.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

CACHE_DIR=${LEGACY_FRUIT_CACHE:-/var/cache/legacy-fruit-shell}

# ─── EasySur v1.2.1 (MATE + Cinnamon + GTK 3/4 + Metacity 1+3) ──────
EASY_URL="https://github.com/amonisachicken/easysur-gtk-theme/releases/download/v1.2.1/EasySur-v1.2.1-themes.tar.xz"
EASY_SHA="98e1acb50d3a29809ef7735e3b5f9c588742f0db0b9a8b31a50105700d86e5f2"
EASY_ARCHIVE="$CACHE_DIR/EasySur-v1.2.1-themes.tar.xz"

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

log "EasySur v1.2.1 → $THEME_DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] tar -xJf %s -C %s\n' "$EASY_ARCHIVE" "$THEME_DEST"
else
  install -d "$THEME_DEST"
  tar -xJf "$EASY_ARCHIVE" -C "$THEME_DEST"
fi

# EasySur 的浅色主题默认也给面板用白字（为深色桌面设计）。本 MATE 移植在浅色
# 模式下使用浅底，需要把 MATE 面板/全局菜单的字和图标改成深色；深色模式保持
# 白字。覆盖只作用于 MATE 面板选择器，写进主题 CSS 后随 gtk-theme 切换自动
# 生效，不需要重启面板。
patch_panel_foreground() { # css color
  local css="$1" color="$2"
  [ -f "$css" ] || die "缺少 $css"
  cat >> "$css" <<EOF

/* >>> legacy-fruit-shell MATE panel foreground >>> */
.mate-panel-menu-bar menubar,
.mate-panel-menu-bar #PanelApplet label,
.mate-panel-menu-bar #PanelApplet image,
.mate-panel-menu-bar button,
.mate-panel-menu-bar #PanelApplet > button.toggle,
.mate-panel-menu-bar #tasklist-button,
.mate-panel-menu-bar button label,
.mate-panel-menu-bar button image,
.mate-panel-menu-bar #PanelApplet > button.toggle label,
.mate-panel-menu-bar #PanelApplet > button.toggle image,
.mate-panel-menu-bar #tasklist-button label,
.mate-panel-menu-bar #tasklist-button image,
panel-toplevel.background menubar,
panel-toplevel.background #PanelApplet label,
panel-toplevel.background #PanelApplet image,
panel-toplevel.background button,
panel-toplevel.background #PanelApplet > button.toggle,
panel-toplevel.background #tasklist-button,
panel-toplevel.background button label,
panel-toplevel.background button image,
panel-toplevel.background #PanelApplet > button.toggle label,
panel-toplevel.background #PanelApplet > button.toggle image,
panel-toplevel.background #tasklist-button label,
panel-toplevel.background #tasklist-button image,
.mate-panel-menu-bar menubar > menuitem,
panel-toplevel.background menubar > menuitem,
.mate-panel-menu-bar menubar.-vala-panel-appmenu-private > menuitem,
panel-toplevel.background menubar.-vala-panel-appmenu-private > menuitem,
.mate-panel-menu-bar menubar.-vala-panel-appmenu-private > menuitem > label,
panel-toplevel.background menubar.-vala-panel-appmenu-private > menuitem > label {
    color: $color;
}
.mate-panel-menu-bar button:hover,
.mate-panel-menu-bar #PanelApplet > button.toggle:hover,
.mate-panel-menu-bar #tasklist-button:hover,
.mate-panel-menu-bar button:hover label,
.mate-panel-menu-bar button:hover image,
.mate-panel-menu-bar #PanelApplet > button.toggle:hover label,
.mate-panel-menu-bar #PanelApplet > button.toggle:hover image,
.mate-panel-menu-bar #tasklist-button:hover label,
.mate-panel-menu-bar #tasklist-button:hover image,
panel-toplevel.background button:hover,
panel-toplevel.background #PanelApplet > button.toggle:hover,
panel-toplevel.background #tasklist-button:hover,
panel-toplevel.background button:hover label,
panel-toplevel.background button:hover image,
panel-toplevel.background #PanelApplet > button.toggle:hover label,
panel-toplevel.background #PanelApplet > button.toggle:hover image,
panel-toplevel.background #tasklist-button:hover label,
panel-toplevel.background #tasklist-button:hover image,
.mate-panel-menu-bar menubar.-vala-panel-appmenu-private > menuitem:hover,
.mate-panel-menu-bar menubar.-vala-panel-appmenu-private > menuitem:hover > label,
panel-toplevel.background menubar.-vala-panel-appmenu-private > menuitem:hover,
panel-toplevel.background menubar.-vala-panel-appmenu-private > menuitem:hover > label {
    color: $color;
}
/* fcitx5 的 input-keyboard-symbolic 在 28px 面板里会按 24px 渲染，比其它托盘图标大；
   通知区固定 16px，图标尺寸与旁边托盘图标一致。 */
na-tray-applet {
    -NaTrayApplet-icon-size: 16px;
}
/* <<< legacy-fruit-shell MATE panel foreground <<< */
EOF
}
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 在 EasySur-Light / EasySur-Dark 的 gtk.css 追加 MATE 面板前景色"
else
  patch_panel_foreground "$THEME_DEST/EasySur-Light/gtk-3.0/gtk.css" '#363636'
  patch_panel_foreground "$THEME_DEST/EasySur-Dark/gtk-3.0/gtk.css" '#ffffff'
  ok "MATE 面板前景色已写入主题 CSS（Light 黑字 / Dark 白字）"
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
log "安装面板苹果菜单图标（浅色/深色两套）"
if [ "$DRY_RUN" -eq 0 ]; then
  install -d "$ICON_DEST/hicolor/scalable/apps"
  for icon in fruit-start.svg fruit-start-dark.svg; do
    rm -f "$ICON_DEST/hicolor/scalable/apps/$icon"
    install -m644 "$CONFIG/icons/$icon" \
      "$ICON_DEST/hicolor/scalable/apps/$icon"
  done
  ok "面板菜单图标：fruit-start.svg（浅色）/ fruit-start-dark.svg（深色）"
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
