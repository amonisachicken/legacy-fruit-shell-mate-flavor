#!/usr/bin/env bash
# Install software packages for Legacy Fruit Shell on MATE.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行：$0"

# Core packages — everything that's part of the fruit-shell experience.
PKGS=(
  libgtk-4-1
  dconf-cli gsettings-desktop-schemas
  xdotool wmctrl desktop-file-utils hicolor-icon-theme
  build-essential pkg-config libgtk-3-dev libmate-panel-applet-dev
  curl ca-certificates git xz-utils
  pavucontrol

  # Input method
  fcitx5 fcitx5-chinese-addons fcitx5-config-qt
  fcitx5-frontend-gtk3 fcitx5-frontend-gtk4
  fonts-inter fonts-noto-cjk

  # MATE desktop + apps (mate-screenshot is part of mate-utils)
  mate-desktop-environment-core mate-panel marco caja mate-control-center mate-tweak
  mate-applet-appmenu mate-utils mate-screensaver
  mate-terminal mate-power-manager mate-notification-daemon
  mate-system-monitor featherpad pluma
  appmenu-gtk3-module appmenu-registrar

  # For compiling the panel applet
  python3 python3-gi gir1.2-gtk-3.0

  # Maintenance shell (port of the XFCE project line)
  zsh zsh-autosuggestions zsh-syntax-highlighting
)

OPTIONAL=(
  fonts-cascadia-code
  fonts-noto-color-emoji
  fcitx5-frontend-qt5 fcitx5-frontend-qt6
  # Podium X11 and Plank Reloaded are installed separately by install-dock.sh
)

log "apt-get update"
run apt-get update -o Acquire::Retries=3

log "安装核心软件包（${#PKGS[@]} 个）"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] apt-get install -y --no-install-recommends %s\n' "${PKGS[*]}"
else
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PKGS[@]}"
fi

log "安装可选组件"
for p in "${OPTIONAL[@]}"; do
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] apt-get install -y $p"
  else
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$p" \
      || warn "可选包 $p 不可用，跳过"
  fi
done

ok "软件包就绪"
