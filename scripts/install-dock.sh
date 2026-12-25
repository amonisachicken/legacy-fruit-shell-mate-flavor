#!/usr/bin/env bash
# 安装 Plank Dock（Fruit 主题）+ 可选 Podium 启动台 + MATE 桌面图标覆盖。
# 以桌面用户运行（不要 sudo）；系统主题由 install-themes.sh 负责。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）：Dock 配置写在 ~/.config 下"
require_x11
need_file "$CONFIG/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf"
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-MATE}"
export XDG_SESSION_TYPE=x11

PODIUM_URL="https://github.com/amonisachicken/podium-x11/releases/download/v0.1.3/podium-x11-x86_64-linux.tar.gz"
PODIUM_SHA="cfca05906dbb728862bbb88200f2c3d37cf90d478b6af668e7940fd1e922413f"
PODIUM_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/legacy-fruit-shell"
PODIUM_TAR="$PODIUM_CACHE/podium-x11-x86_64-linux.tar.gz"
HAVE_PODIUM=0

install_podium() {
  [ "$(uname -m)" = "x86_64" ] || { warn "Podium 预编译包仅 x86_64，跳过启动台"; return 0; }
  command -v curl >/dev/null 2>&1 || { warn "缺少 curl，跳过 Podium"; return 0; }
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 下载并安装 Podium"
    HAVE_PODIUM=1
    return 0
  fi
  install -d "$PODIUM_CACHE"
  if ! printf '%s  %s\n' "$PODIUM_SHA" "$PODIUM_TAR" | sha256sum -c --status 2>/dev/null; then
    log "下载 Podium X11（可选）"
    if ! curl -fsSL --retry 2 --connect-timeout 15 -o "$PODIUM_TAR.part" "$PODIUM_URL"; then
      warn "Podium 下载失败，跳过启动台（Dock 仍可用）"
      rm -f "$PODIUM_TAR.part"
      return 0
    fi
    printf '%s  %s\n' "$PODIUM_SHA" "$PODIUM_TAR.part" | sha256sum -c --status || {
      warn "Podium 校验失败，跳过启动台"
      rm -f "$PODIUM_TAR.part"
      return 0
    }
    mv "$PODIUM_TAR.part" "$PODIUM_TAR"
  fi

  install -d "$HOME/.cache"
  log "安装 Podium X11（用户级）"
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  tar -xzf "$PODIUM_TAR" -C "$tmp"
  install -Dm755 "$tmp/podium-x11" "$HOME/.local/bin/podium-x11"
  install -d "$HOME/.local/share/applications" "$HOME/.local/share/metainfo" \
    "$HOME/.local/share/icons/hicolor"
  cp -a "$tmp/hicolor/." "$HOME/.local/share/icons/hicolor/"
  install -m644 "$tmp/dev.podium.PodiumX11.desktop" \
    "$HOME/.local/share/applications/dev.podium.PodiumX11.desktop"
  install -m644 "$tmp/dev.podium.PodiumX11.metainfo.xml" \
    "$HOME/.local/share/metainfo/dev.podium.PodiumX11.metainfo.xml"
  sed -i "s|^Exec=podium-x11|Exec=$HOME/.local/bin/podium-x11|" \
    "$HOME/.local/share/applications/dev.podium.PodiumX11.desktop"
  rm -rf "$tmp"
  trap - EXIT
  gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
  update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
  HAVE_PODIUM=1
}

install_podium

# ────────────────────────────────────────────────────────────────
log "确认 Plank Reloaded"
if [ "$DRY_RUN" -eq 1 ]; then
  bash "$(dirname "$0")/install-plank-reloaded.sh" --dry-run
else
  bash "$(dirname "$0")/install-plank-reloaded.sh"
fi
if ! command -v plank >/dev/null 2>&1; then
  warn "未找到 plank；Plank Reloaded 安装失败，Dock 跳过"
else
  log "安装 Fruit Plank 主题"
  for t in Fruit-Light Fruit-Dark; do
    run install -Dm644 "$CONFIG/plank/themes/$t/dock.theme" \
      "$HOME/.local/share/plank/themes/$t/dock.theme"
  done

  log "写入 Caja 启动器与图标（用户级覆盖系统 .desktop）"
  for size in 48 64 128 256; do
    run install -Dm644 "$CONFIG/icons/fruit-caja-$size.png" \
      "$HOME/.local/share/icons/hicolor/${size}x${size}/apps/fruit-caja.png"
  done
  run install -Dm644 "$CONFIG/mate/apps/caja.desktop" \
    "$HOME/.local/share/applications/caja.desktop"
  # 设置中心图标名与 .desktop；用 org.mate.control-center 作为图标名，避免覆盖通用名。
  run install -Dm644 "$CONFIG/icons/org.mate.control-center.svg" \
    "$HOME/.local/share/icons/hicolor/scalable/apps/org.mate.control-center.svg"
  run install -Dm644 "$CONFIG/mate/apps/mate-control-center.desktop" \
    "$HOME/.local/share/applications/mate-control-center.desktop"
  # WhiteSur 主题里同样覆盖（运行窗口/菜单/设置窗口图标统一）
  for theme in WhiteSur WhiteSur-light WhiteSur-dark; do
    [ -d "$HOME/.local/share/icons/$theme" ] || continue
    run install -Dm644 "$CONFIG/icons/org.mate.control-center.svg" \
      "$HOME/.local/share/icons/$theme/apps/scalable/org.mate.control-center.svg"
    run install -Dm644 "$CONFIG/icons/org.mate.control-center.svg" \
      "$HOME/.local/share/icons/$theme/preferences/32/org.mate.control-center.svg"
  done
  gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true

  log "写入回收站启动器"
  if [ "$DRY_RUN" -eq 0 ]; then
  cat > "$HOME/.local/share/applications/fruit-trash.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Trash
Name[zh_CN]=回收站
Comment=Open the trash
Exec=caja trash:///
Icon=user-trash
Terminal=false
Categories=Utility;FileManager;
EOF
  fi
  run update-desktop-database "$HOME/.local/share/applications" || true

  log "写入 Plank dock 项与设置"
  LAUNCHERS="$HOME/.config/plank/dock1/launchers"
  run install -d "$LAUNCHERS"
  run rm -f "$LAUNCHERS"/*.dockitem 2>/dev/null || true
  DOCK_ITEMS=()
  dock_item() { [ "$DRY_RUN" -eq 1 ] && return 0; printf '[PlankDockItemPreferences]\nLauncher=file://%s\n' "$2" > "$LAUNCHERS/$1"; }
  add_item() { dock_item "$1.dockitem" "$2"; DOCK_ITEMS+=("$1.dockitem"); }

  add_item caja "$HOME/.local/share/applications/caja.desktop"
  [ "$HAVE_PODIUM" -eq 1 ] && add_item podium-x11 "$HOME/.local/share/applications/dev.podium.PodiumX11.desktop"
  for app in firefox thunderbird; do
    [ -f "/usr/share/applications/$app.desktop" ] && add_item "$app" "/usr/share/applications/$app.desktop"
  done
  # Chromium 若已安装，固定到 Dock 的启动项必须指向 wrapper 桌面文件；
  # 指向 /usr/share/applications/chromium.desktop 的旧项会走 /usr/bin/chromium 并段错误。
  if [ -x /usr/bin/chromium ]; then
    if [ -f /usr/local/share/applications/chromium.desktop ]; then
      add_item chromium /usr/local/share/applications/chromium.desktop
    elif [ -f /usr/share/applications/chromium.desktop ]; then
      add_item chromium /usr/share/applications/chromium.desktop
    fi
  fi
  add_item mate-terminal /usr/share/applications/mate-terminal.desktop
  add_item mate-system-monitor /usr/share/applications/mate-system-monitor.desktop
  add_item mate-control-center "$HOME/.local/share/applications/mate-control-center.desktop"
  add_item trash "$HOME/.local/share/applications/fruit-trash.desktop"

  items=""
  for i in "${DOCK_ITEMS[@]}"; do
    items+="${items:+,}'$i'"
  done

  S="net.launchpad.plank.dock.settings:/net/launchpad/plank/docks/dock1/"
  if gsettings list-keys "$S" >/dev/null 2>&1; then
    run gsettings set "$S" theme "'Fruit-Light'"
    run gsettings set "$S" position "'bottom'"
    run gsettings set "$S" alignment "'center'"
    run gsettings set "$S" icon-size 48
    run gsettings set "$S" zoom-enabled false
    run gsettings set "$S" zoom-percent 150
    run gsettings set "$S" hide-mode "'none'"
    run gsettings set "$S" pinned-only false
    run gsettings set "$S" current-workspace-only false
    run gsettings set "$S" lock-items false
    run gsettings set "$S" tooltips-enabled true
    run gsettings set "$S" dock-items "[$items]"
  fi

  log "写入 Plank 登录自启动"
  if [ "$DRY_RUN" -eq 0 ]; then
  mkdir -p "$HOME/.config/autostart"
  cat > "$HOME/.config/autostart/plank.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Plank
Comment=macOS-like dock
Exec=plank
OnlyShowIn=MATE;
X-GNOME-Autostart-Phase=Applications
X-GNOME-Autostart-Delay=2
EOF
  fi

  if [ "$HAVE_PODIUM" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then
    log "写入 Podium 登录自启动"
    cat > "$HOME/.config/autostart/dev.podium.PodiumX11.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Podium X11
Name[zh_CN]=Podium X11 启动台
Comment=Launchpad-style application launcher for X11
Exec=$HOME/.local/bin/podium-x11 service
Icon=dev.podium.PodiumX11
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
OnlyShowIn=MATE;
EOF
  fi

  log "安装 bamfdaemon 用户 drop-in（等待 X / 重试，保证 Plank 拿得到图标几何）"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] install bamfdaemon user drop-in → ~/.config/systemd/user/bamfdaemon.service.d/"
  else
    install -d "$HOME/.config/systemd/user/bamfdaemon.service.d"
    install -m644 "$CONFIG/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf" \
      "$HOME/.config/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf"
    systemctl --user daemon-reload >/dev/null 2>&1 || true
    systemctl --user reset-failed bamfdaemon >/dev/null 2>&1 || true
    systemctl --user start bamfdaemon >/dev/null 2>&1 || true
  fi

  if [ "$DRY_RUN" -eq 0 ]; then
    install -d "$HOME/.cache"
    log "启动 Plank"
    pkill -9 -x plank 2>/dev/null || true
    sleep 1
    nohup plank >"$HOME/.cache/legacy-fruit-plank.log" 2>&1 &
    if [ "$HAVE_PODIUM" -eq 1 ]; then
      pkill -9 -x podium-x11 2>/dev/null || true
      nohup "$HOME/.local/bin/podium-x11" service >"$HOME/.cache/legacy-fruit-podium.log" 2>&1 &
    fi
    sleep 2
    printf '    Plank: '; pgrep -x plank >/dev/null && ok "running" || warn "未启动（看 ~/.cache/legacy-fruit-plank.log）"
    if [ "$HAVE_PODIUM" -eq 1 ]; then
      printf '    Podium: '; pgrep -x podium-x11 >/dev/null && ok "running" || warn "未启动（看 ~/.cache/legacy-fruit-podium.log）"
    fi
  fi
fi

ok "Dock 安装完成"
