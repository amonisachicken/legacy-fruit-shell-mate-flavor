#!/usr/bin/env bash
# Optional Compiz layer: install Compiz 0.8.18, build the custom
# gtk-window-decorator and maximizezoom plugin, and install them.
# Must run as root; scripts/install.sh calls this as an optional layer.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
export DRY_RUN

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行 install-compiz.sh。"

GWD_SRC="$REPO_DIR/compiz/gtk-window-decorator/gtk-window-decorator.c"
PLUGIN_SRC="$REPO_DIR/compiz/maximizezoom/maximizezoom.c"
PLUGIN_XML="$REPO_DIR/compiz/maximizezoom/maximizezoom.xml"
for f in "$GWD_SRC" "$PLUGIN_SRC" "$PLUGIN_XML"; do
  [ -f "$f" ] || die "缺少 Compiz 可选层源码：$f"
done

compiz_candidate() {
  LC_ALL=C apt-cache policy compiz 2>/dev/null |
    awk '/^[[:space:]]*Candidate:/ {print $2; exit}'
}

VERSION="$(compiz_candidate)"
if [ "$DRY_RUN" -eq 0 ] && { [ -z "$VERSION" ] || [ "$VERSION" = "(none)" ]; }; then
  log "apt 索引缺少 compiz，先更新软件包索引"
  apt-get update
  VERSION="$(compiz_candidate)"
fi
case "$VERSION" in
  *0.8.18*) ;;
  *) die "Compiz 可选层当前只支持 compiz 0.8.18（Debian 12/13）。当前候选版本：${VERSION:-未找到}。Ubuntu/Mint 的 Compiz 0.9 不支持。" ;;
esac

PACKAGES=(
  compiz
  compiz-mate
  compizconfig-settings-manager
  compiz-plugins
  compiz-plugins-main
  compiz-plugins-extra
  compiz-dev
  build-essential
  pkg-config
  libmarco-dev
  libwnck-3-dev
  libdecoration0-dev
  libgtk-3-dev
  libglib2.0-dev
  libcairo2-dev
  libpango1.0-dev
  libdbus-glib-1-dev
  libxi-dev
  libxrender-dev
  libx11-dev
  xdotool
)

log "安装 Compiz 0.8.18 及自定义装饰器所需的构建依赖"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] apt-get install -y --no-install-recommends %s\n' "${PACKAGES[*]}"
else
  DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${PACKAGES[@]}"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  INSTALLED_VERSION="$(dpkg-query -W -f='${Version}' compiz)"
  case "$INSTALLED_VERSION" in
    *0.8.18*) ;;
    *) die "安装后的 compiz 版本不符：$INSTALLED_VERSION" ;;
  esac
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

log "编译自定义 gtk-window-decorator"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] gcc -O2 ... -o gtk-window-decorator compiz/gtk-window-decorator/gtk-window-decorator.c"
  echo "    [dry-run] install -Dm755 gtk-window-decorator /usr/local/bin/gtk-window-decorator"
else
  need_cmd gcc
  need_cmd pkg-config
  pkg-config --exists libwnck-3.0 gtk+-3.0 libdecoration libmarco-private \
    dbus-glib-1 xi x11 xrender ||
    die "缺少 gtk-window-decorator 的构建依赖（libmarco-dev / libwnck-3-dev / libdecoration0-dev 等）"

  gcc -O2 -Wall -Wno-deprecated-declarations \
    -DUSE_MARCO -DHAVE_MARCO_1_22_2 -DUSE_GSETTINGS -DUSE_DBUS_GLIB \
    -DHAVE_XINPUT2 -DGETTEXT_PACKAGE='"compiz"' \
    -DLOCALEDIR='"/usr/share/locale"' -I/usr/include/compiz \
    -o "$TMP/gtk-window-decorator" "$GWD_SRC" \
    $(pkg-config --cflags --libs libwnck-3.0 gtk+-3.0 libdecoration \
      libmarco-private dbus-glib-1 xi x11 xrender) \
    -lm -ldl

  install -Dm755 "$TMP/gtk-window-decorator" /usr/local/bin/gtk-window-decorator
fi

log "编译 maximizezoom 插件"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] gcc -shared -fPIC ... -o libmaximizezoom.so compiz/maximizezoom/maximizezoom.c"
  echo "    [dry-run] install libmaximizezoom.so /usr/lib/compiz/"
  echo "    [dry-run] install maximizezoom.xml /usr/share/compiz/"
else
  gcc -shared -fPIC -O2 -Wall -Wno-deprecated-declarations \
    -Wno-unused-parameter \
    $(pkg-config --cflags compiz) -I/usr/include/compiz \
    -o "$TMP/libmaximizezoom.so" "$PLUGIN_SRC" \
    $(pkg-config --libs compiz) -lm

  install -Dm644 "$TMP/libmaximizezoom.so" /usr/lib/compiz/libmaximizezoom.so
  install -Dm644 "$PLUGIN_XML" /usr/share/compiz/maximizezoom.xml
fi

if [ "$DRY_RUN" -eq 1 ]; then
  ok "Compiz 可选层 dry-run 完成（未安装）"
else
  ok "Compiz 可选层已安装（Compiz 0.8.18）"
  printf '    自定义装饰器：/usr/local/bin/gtk-window-decorator\n'
  printf '    自定义插件：  /usr/lib/compiz/libmaximizezoom.so\n'
  printf '    重新登录后才会生效；配置由 scripts/apply-compiz.sh 应用。\n'
fi
