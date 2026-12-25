#!/usr/bin/env bash
# 把 Fruit Shell 的 MATE 外观 / 面板 / 窗口装饰 / 快捷键应用到当前会话。
# 壁纸完全不参与：保持 MATE 桌面当前设置。
# 以桌面用户运行，不要 sudo。
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

MODE=light
RESTART_PANEL=1
while [ $# -gt 0 ]; do
  case "$1" in
    --mode) MODE="${2:-light}"; shift ;;
    --light) MODE=light ;;
    --dark) MODE=dark ;;
    --no-restart) RESTART_PANEL=0 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) die "未知参数：$1" ;;
  esac
  shift
done
case "$MODE" in light|dark) ;; *) die "--mode 只能是 light 或 dark" ;; esac

[ "$(id -u)" -ne 0 ] || die "请以桌面用户运行（不要 sudo）"
require_x11
# 从 SSH/脚本里启动 Plank 时它靠这两个变量判断会话类型。
export XDG_SESSION_TYPE="${XDG_SESSION_TYPE:-x11}"
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-MATE}"

if [ "$MODE" = dark ]; then
  THEME=EasySur-Dark
  ICONS=WhiteSur-dark
  PLANK_THEME="Fruit-Dark"
  PANEL_BG='rgba(0,0,0,0.8)'
  APPLE_ICON=/usr/share/icons/hicolor/scalable/apps/fruit-start-dark.svg
else
  THEME=EasySur-Light
  ICONS=WhiteSur-light
  PLANK_THEME="Fruit-Light"
  PANEL_BG='rgba(255,255,255,0.8)'
  APPLE_ICON=/usr/share/icons/hicolor/scalable/apps/fruit-start.svg
fi

mkdir -p "$HOME/.cache"

log "主题：$THEME / 图标：$ICONS"

# ---------------------------------------------------------------- 字体与 GTK
gset_str org.mate.interface gtk-theme "$THEME"
gset_str org.mate.interface icon-theme "$ICONS"
gset_str org.mate.interface font-name 'Inter 10'
gset_str org.mate.interface document-font-name 'Inter 10'
# 不用 grep -q：pipefail 下 grep 提前退出会让 fc-list 收到 SIGPIPE 而误判为未安装。
if fc-list 2>/dev/null | grep -i 'Cascadia Code' >/dev/null; then
  MONO_FONT='Cascadia Code 10'
else
  MONO_FONT='Monospace 10'
fi
gset_str org.mate.interface monospace-font-name "$MONO_FONT"

# 终端（mate-terminal）与 XFCE 线 terminalrc 对齐：Cascadia Code 10（无则系统等宽）、
# 深色底、90x24、同一套 16 色调色板。MATE 的颜色是 #RRRRGGGGBBBB（16 位/通道）。
if gsettings list-keys org.mate.terminal.profile >/dev/null 2>&1; then
  TP='org.mate.terminal.profile:/org/mate/terminal/profiles/default/'
  gset "$TP" use-system-font false
  gset_str "$TP" font "$MONO_FONT"
  gset "$TP" use-theme-colors false
  gset_str "$TP" foreground-color '#E6E6E6E6E6E6'
  gset_str "$TP" background-color '#1E1E1E1E1E1E'
  gset_str "$TP" palette '#1E1E1E1E1E1E:#C5C50F0F1F1F:#1313A1A10E0E:#C1C19C9C0000:#00003737DADA:#888817179898:#3A3A9696DDDD:#E6E6E6E6E6E6:#767676767676:#E7E748485656:#1616C6C60C0C:#F9F9F1F1A5A5:#3B3B7878FFFF:#B4B400009E9E:#6161D6D6D6D6:#F2F2F2F2F2F2'
  gset "$TP" bold-color-same-as-fg true
  gset "$TP" use-custom-default-size true
  gset "$TP" default-size-columns 90
  gset "$TP" default-size-rows 24
fi

# 光标主题在 MATE 的独立 schema 里（不在 org.mate.interface）。
gset_str org.mate.peripherals-mouse cursor-theme 'Adwaita'
# 字体渲染：dpi 96 / 灰度抗锯齿 / slight hinting / RGB 顺序。
gset org.mate.font-rendering dpi 96.0
gset_str org.mate.font-rendering antialiasing 'rgba'
gset_str org.mate.font-rendering hinting 'slight'
gset_str org.mate.font-rendering rgba-order 'rgb'

# GTK 客户端装饰（Chromium 等）也用左侧交通灯：关、最小化、最大化。
gset_str org.mate.interface gtk-decoration-layout 'close,minimize,maximize:'

# 全局菜单与输入法（MATE 的 XSettings 侧开关）。
gset org.mate.interface gtk-shell-shows-app-menu true
gset org.mate.interface gtk-shell-shows-menubar true
gset_str org.mate.interface gtk-im-module 'fcitx'

# 触摸板：默认开启自然滚动和水平滚动；Podium 用横向滚动切换启动台页面。
# MATE 默认关闭自然滚动及两指/边缘水平滚动。
if gsettings list-keys org.mate.peripherals-touchpad >/dev/null 2>&1; then
  gset org.mate.peripherals-touchpad natural-scroll true
  gset org.mate.peripherals-touchpad horizontal-two-finger-scrolling true
  gset org.mate.peripherals-touchpad horizontal-edge-scrolling true
  # 与 XFCE 线的 bcm5974 tap-to-click 对齐
  gset org.mate.peripherals-touchpad tap-to-click true
fi

# 桌面系统图标：参照开发机当前 MATE Tweak 设置，默认隐藏主文件夹、计算机、
# 网络、回收站和挂载卷；用户文件图标仍由 org.mate.background show-desktop-icons
# 控制，安装器不强制改变该总开关。
if gsettings list-keys org.mate.caja.desktop >/dev/null 2>&1; then
  for key in home-icon-visible computer-icon-visible network-icon-visible \
             trash-icon-visible volumes-visible; do
    gset org.mate.caja.desktop "$key" false
  done
fi

# GTK3 全局菜单模块：写 ~/.config/gtk-3.0/settings.ini（合并已有值），
# 避免依赖登录时注入 GTK_MODULES；XSettings 不发布 Gtk/Modules，不会被覆盖。
GTK3_DIR="$HOME/.config/gtk-3.0"
GTK3_INI="$GTK3_DIR/settings.ini"
if [ "${DRY_RUN:-0}" -eq 1 ]; then
  printf '    [dry-run] 确保 %s 含 gtk-modules=appmenu-gtk-module\n' "$GTK3_INI"
else
  mkdir -p "$GTK3_DIR"
  tmp_ini="$(mktemp)"
  if [ -f "$GTK3_INI" ]; then
    if grep -q '^\[Settings\]' "$GTK3_INI"; then
      if grep -q '^gtk-modules=' "$GTK3_INI"; then
        awk '/^gtk-modules=/ && $0 !~ /appmenu-gtk-module/ { print $0 ":appmenu-gtk-module"; next } { print }' \
          "$GTK3_INI" > "$tmp_ini"
      else
        awk '{ print } /^\[Settings\]/ && !done { print "gtk-modules=appmenu-gtk-module"; done=1 }' \
          "$GTK3_INI" > "$tmp_ini"
      fi
    else
      { cat "$GTK3_INI"; printf '\n[Settings]\ngtk-modules=appmenu-gtk-module\n'; } > "$tmp_ini"
    fi
  else
    printf '[Settings]\ngtk-modules=appmenu-gtk-module\n' > "$tmp_ini"
  fi
  mv "$tmp_ini" "$GTK3_INI"
fi

# 全局菜单对齐：app 标题（纯 Latin，Inter）与中文菜单（回退 Noto Sans CJK）
# 的字体基线差 1px。给 appmenu 的 menubar 统一指定 Noto Sans CJK SC 为首选
# 字体，使 Latin 与 CJK 都使用同一套字体度量；中英文界面都能对齐。
GTK3_CSS="$GTK3_DIR/gtk.css"
if [ "${DRY_RUN:-0}" -eq 1 ]; then
  printf '    [dry-run] 确保 %s 含 appmenu 基线对齐规则\n' "$GTK3_CSS"
else
  mkdir -p "$GTK3_DIR"
  if ! grep -q 'legacy-fruit-shell appmenu baseline' "$GTK3_CSS" 2>/dev/null; then
    {
      if [ -s "$GTK3_CSS" ]; then printf '\n'; fi
      cat <<'EOF'
/* >>> legacy-fruit-shell appmenu baseline >>> */
/* 统一 app 标题与菜单文字的回退字体，避免 Inter 与 Noto Sans CJK 的基线差 1px */
menubar.-vala-panel-appmenu-private {
    font-family: "Noto Sans CJK SC", "Inter", sans-serif;
}
/* <<< legacy-fruit-shell appmenu baseline <<< */
EOF
    } >> "$GTK3_CSS"
  fi
fi

# Caja 前进/后退按钮只显示图标：GtkUIManager 把 UI XML 里的 toolitem
# name 作为 widget name，因此可以只用 CSS 隐藏 #Back/#Forward 的 label。
# 不用改 org.mate.interface toolbar-style（那会同时影响所有工具栏）。
if [ "${DRY_RUN:-0}" -eq 1 ]; then
  printf '    [dry-run] 确保 %s 含 Caja 前进/后退隐藏标签规则\n' "$GTK3_CSS"
else
  mkdir -p "$GTK3_DIR"
  if ! grep -q 'legacy-fruit-shell caja toolbar labels' "$GTK3_CSS" 2>/dev/null; then
    {
      if [ -s "$GTK3_CSS" ]; then printf '\n'; fi
      cat <<'EOF'
/* >>> legacy-fruit-shell caja toolbar labels >>> */
/* Caja 前进/后退按钮只显示图标，不显示文字标签。
   Back/Forward 是 GtkUIManager 以 UI XML 的 name 命名的 toolbutton，
   所以只需要 GTK CSS 覆盖，不需要编译 Caja。 */
toolbar #Back label,
toolbar #Forward label {
    font-size: 0;
    min-width: 0;
    min-height: 0;
    padding: 0;
    margin: 0;
}
/* <<< legacy-fruit-shell caja toolbar labels <<< */
EOF
    } >> "$GTK3_CSS"
  fi
fi

# Caja 前进/后退旁的历史下拉箭头：它是 GtkMenuToolButton 内部的
# GtkMenuButton（CSS 节点 button.popup）。只移除箭头按钮；主按钮、键盘快捷键
# 和“转到”菜单里的历史列表都保留。
# GTK CSS 没有 display:none：用 opacity 隐藏，并用负 margin 折叠箭头
# 那个 16px GtkImage 占用的宽度，否则工具栏上会留下空位。
if [ "${DRY_RUN:-0}" -eq 1 ]; then
  printf '    [dry-run] 确保 %s 含 Caja 历史箭头隐藏规则\n' "$GTK3_CSS"
else
  mkdir -p "$GTK3_DIR"
  if ! grep -q 'legacy-fruit-shell caja history arrows' "$GTK3_CSS" 2>/dev/null; then
    {
      if [ -s "$GTK3_CSS" ]; then printf '\n'; fi
      cat <<'EOF'
/* >>> legacy-fruit-shell caja history arrows >>> */
/* Back/Forward 旁的历史下拉箭头是 GtkMenuToolButton 内部的 GtkMenuButton
   (button.popup)。隐藏它并用负 margin 折叠 16px 图标的宽度；主按钮保留。 */
toolbar #Back button.popup,
toolbar #Forward button.popup {
    opacity: 0;
    min-width: 0;
    min-height: 0;
    padding: 0;
    margin: 0;
    border-width: 0;
    background: none;
    box-shadow: none;
}

toolbar #Back button.popup image,
toolbar #Forward button.popup image {
    min-width: 0;
    min-height: 0;
    padding: 0;
    margin: 0 -8px;
}
/* <<< legacy-fruit-shell caja history arrows <<< */
EOF
    } >> "$GTK3_CSS"
  fi
fi

# ---------------------------------------------------------------- 窗口管理器（Marco）
log "Marco 主题：$THEME（metacity-1）"
gset_str org.mate.Marco.general theme "$THEME"
gset_str org.mate.Marco.general titlebar-font 'Inter Bold 10'
gset org.mate.Marco.general titlebar-uses-system-font false
gset_str org.mate.Marco.general button-layout 'close,minimize,maximize:'
gset_str org.mate.Marco.general action-double-click-titlebar 'toggle_maximize'
gset org.mate.Marco.general compositing-manager true
gset org.mate.Marco.general allow-tiling true
gset org.mate.Marco.general allow-top-tiling true
gset org.mate.Marco.general allow-tile-cycling true
gset org.mate.Marco.general center-new-windows true
gset org.mate.Marco.general num-workspaces 4
gset org.mate.Marco.workspace-names name-1 "'桌面 1'"
gset org.mate.Marco.workspace-names name-2 "'桌面 2'"
gset org.mate.Marco.workspace-names name-3 "'桌面 3'"
gset org.mate.Marco.workspace-names name-4 "'桌面 4'"

# ---------------------------------------------------------------- 快捷键
# 不碰 <Super>/<Mod4>：Podium 的 Super+Space 靠 XGrabKey，多余的 Super grab
# 会让启动台收不到按键。
#   Print → 全屏截图；Shift+Print → 区域截图；Ctrl+Alt+T → 终端。
gset_str org.mate.Marco.keybinding-commands command-9 'mate-screenshot'
gset_str org.mate.Marco.global-keybindings run-command-9 'Print'
gset_str org.mate.Marco.keybinding-commands command-10 'mate-screenshot --area'
gset_str org.mate.Marco.global-keybindings run-command-10 '<Shift>Print'
gset_str org.mate.Marco.keybinding-commands command-11 'mate-terminal'
gset_str org.mate.Marco.global-keybindings run-command-11 '<Primary><Alt>t'

# ---------------------------------------------------------------- 面板
log "应用面板布局（fruit）"
if gsettings list-keys org.mate.panel >/dev/null 2>&1; then
  if [ "$RESTART_PANEL" -eq 1 ]; then
    # 用 gsettings 写 default-layout 再 --reset：mate-panel --layout 在部分
    # 版本里只打印消息、不落盘（已在 1.27.1 上实测）。
    gset_str org.mate.panel default-layout 'fruit'
    gset org.mate.panel locked-down false
    gset org.mate.panel enable-sni-support true
    pkill -x mate-panel 2>/dev/null || true
    sleep 1
    mate-panel --reset >/dev/null 2>&1 || true
    sleep 1
    if ! pgrep -x mate-panel >/dev/null; then
      nohup mate-panel >"$HOME/.cache/fruit-shell-panel.log" 2>&1 &
      sleep 3
    fi
    # reset 之后重新确认全局键（reset 主要清面板对象列表，但保险起见）
    gset org.mate.panel enable-sni-support true
    gset org.mate.panel locked-down false
    object_ids="$(gsettings get org.mate.panel object-id-list)"
    if printf '%s' "$object_ids" | grep -q 'fruit-toggle'; then
      ok "面板布局已加载（apple 菜单 / 全局菜单 / 托盘 / 时钟 / 主题部件 / 电源）"
    else
      warn "面板对象列表不完整：$object_ids（注销重登后应恢复）"
    fi
    # 时钟：中文单行格式（MATE 不支持 XFCE 的双行排版）
    if command -v gsettings >/dev/null 2>&1; then
      CLOCK_FMT="$(clock_format)"
      gsettings set "org.mate.panel.applet.clock:/org/mate/panel/objects/clock/prefs/" \
        format "'custom'" 2>/dev/null || true
      gsettings set "org.mate.panel.applet.clock:/org/mate/panel/objects/clock/prefs/" \
        custom-format "'$CLOCK_FMT'" 2>/dev/null || true
    fi
  else
    ok "快速切换：不重建面板"
  fi
  # 顶部面板背景：浅色模式浅底黑字、深色模式深底白字，80% 不透明。
  # MATE 面板只在背景类型为 color/image 时使用背景色；当前的 opacity 实现
  # 把百分比写进 color 的 alpha（opacity 键是 schema 遗留字段，一并写成 80%）。
  BG_SCHEMA='org.mate.panel.toplevel.background:/org/mate/panel/toplevels/top/background/'
  if gsettings list-keys "$BG_SCHEMA" >/dev/null 2>&1; then
    gset "$BG_SCHEMA" color "'$PANEL_BG'"
    gset "$BG_SCHEMA" opacity 52428
    gset "$BG_SCHEMA" type "'color'"
  fi
  # Apple 菜单图标随主题切换：浅色深色 / 深色白色。对象在面板运行时存在；
  # custom-icon 是普通对象属性，面板会即时重载。
  APPLE_OBJ='org.mate.panel.object:/org/mate/panel/objects/apple-menu/'
  if gsettings list-keys "$APPLE_OBJ" >/dev/null 2>&1; then
    gset_str "$APPLE_OBJ" custom-icon "$APPLE_ICON"
  fi
fi

# appmenu-registrar 不会随 GTK 模块自动激活（模块只监听名字），显式拉起并自启动。
REGISTRAR=/usr/libexec/vala-panel/appmenu-registrar
if [ -x "$REGISTRAR" ]; then
  mkdir -p "$HOME/.config/autostart"
  cat > "$HOME/.config/autostart/appmenu-registrar.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=AppMenu Registrar
Comment=Exports GTK menus to the global menu applet
Exec=/usr/libexec/vala-panel/appmenu-registrar --gapplication-service
NoDisplay=true
X-GNOME-Autostart-enabled=true
OnlyShowIn=MATE;
EOF
  if ! pgrep -x appmenu-registr >/dev/null; then
    nohup "$REGISTRAR" --gapplication-service >"$HOME/.cache/fruit-shell-appmenu.log" 2>&1 &
    sleep 1
  fi
fi

# ---------------------------------------------------------------- Plank
if command -v plank >/dev/null 2>&1; then
  S="net.launchpad.plank.dock.settings:/net/launchpad/plank/docks/dock1/"
  if gsettings list-keys "$S" >/dev/null 2>&1; then
    gsettings set "$S" zoom-enabled false 2>/dev/null || true
    gsettings set "$S" icon-size 48 2>/dev/null || true
    current_theme="$(gsettings get "$S" theme 2>/dev/null | tr -d "'")"
    if [ "$current_theme" != "$PLANK_THEME" ]; then
      log "Plank 主题：$PLANK_THEME"
      gsettings set "$S" theme "'$PLANK_THEME'" 2>/dev/null || true
      # Plank 主题变化需要重启 Dock 才完全重载。
      if pgrep -x plank >/dev/null; then
        pkill -x plank 2>/dev/null || true
        sleep 1
      fi
    fi
    if ! pgrep -x plank >/dev/null; then
      XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=MATE \
        nohup plank >"$HOME/.cache/fruit-shell-plank.log" 2>&1 &
      sleep 2
    fi
  fi
fi

# ---------------------------------------------------------------- Podium 自启动
if [ -f "$HOME/.local/share/applications/dev.podium.PodiumX11.desktop" ] && \
   [ -x "$HOME/.local/bin/podium-x11" ]; then
  mkdir -p "$HOME/.config/autostart"
  cat > "$HOME/.config/autostart/dev.podium.PodiumX11.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Podium X11 Service
Comment=macOS 风格启动台（Super+Space）
Exec=$HOME/.local/bin/podium-x11 service
NoDisplay=true
X-GNOME-Autostart-enabled=true
OnlyShowIn=MATE;
EOF
fi

# 壁纸保持用户当前设置：这里完全不动 caja-desktop / org.mate.background。

ok "桌面外观已应用（$MODE）"
