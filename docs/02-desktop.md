# 桌面布局

## 顶部面板（28 px）

布局由 `configs/mate/fruit.layout` 声明，安装到 `/usr/share/mate-panel/layouts/fruit.layout`。
`apply-mate.sh` 写入 `org.mate.panel default-layout` 后执行 `mate-panel --reset` 重新生成面板。
右侧顺序与 legacy-fruit-shell 一致（自左向右）：通知区、时钟、主题切换、电源。

顶部面板背景为 80% 不透明，颜色随模式变化（设置路径
`org.mate.panel.toplevel.background:/org/mate/panel/toplevels/top/background/`）：

- 浅色（EasySur-Light）：`rgba(255,255,255,0.8)`，面板文字/图标为深色，Apple 菜单用深色图标；
- 深色（EasySur-Dark）：`rgba(0,0,0,0.8)`，面板文字/图标为白色，Apple 菜单用白色图标。

注意 MATE 的 `opacity` 实际是写进背景色 alpha 的，而且只有 `type` 为 `color`/`image` 时才生效。
面板前景色来自 `install-themes.sh` 追加到 EasySur 两个主题 `gtk-3.0/gtk.css` 的
MATE 专用覆盖块，所以切换 gtk-theme 时会自动重载，不需要重启面板。

| 位置 | 对象 | 类型 / applet iid | 说明 |
|---|---|---|---|
| 左 | 苹果菜单 | `menu` 对象 | 苹果图标随主题切换：浅色用深色 `fruit-start.svg`，深色用白色 `fruit-start-dark.svg`（均衍生自 WhiteSur 的 `start-here`，GPL-3.0）；菜单内容 `applications:/` |
| 左 | 全局菜单 | `AppmenuAppletFactory::AppmenuApplet` | `mate-applet-appmenu`（vala-panel-appmenu 的 MATE 版）显示当前窗口菜单 |
| 右 | 通知区 | `NotificationAreaAppletFactory::NotificationArea` | 系统托盘 |
| 右 | 时钟 | `ClockAppletFactory::ClockApplet` | 单行中文格式 `周%a %m月%d日 %H:%M`（`org.mate.panel.applet.clock` 的 `format=custom`） |
| 右 | 主题切换 | `FruitThemeToggleAppletFactory::FruitThemeToggle` | 本项目 C 小程序，见 [08-theme-widget.md](08-theme-widget.md) |
| 右 | 电源 | `launcher` 对象 | 启动 `fruit-power.desktop` → `mate-session-save --shutdown-dialog` |

> 为什么用 `menu` 对象而不是 `menu-bar`：`menu-bar` 是 MATE 的经典“位置/系统”菜单，
> 不显示自定义图标；`menu` 对象可以设置 `use-custom-icon`/`custom-icon`，才能做到 Apple 图标。
> 图标固定安装在 `/usr/share/icons/hicolor/scalable/apps/`：`fruit-start.svg`（深色 Apple，浅色面板）和 `fruit-start-dark.svg`（白色 Apple，深色面板）；`apply-mate.sh` 按主题切换 Apple 菜单对象的 `custom-icon`。

## 桌面图标

`apply-mate.sh` 参照开发机当前 MATE Tweak 设置，默认关闭以下系统图标：

```bash
gsettings set org.mate.caja.desktop home-icon-visible false
gsettings set org.mate.caja.desktop computer-icon-visible false
gsettings set org.mate.caja.desktop network-icon-visible false
gsettings set org.mate.caja.desktop trash-icon-visible false
gsettings set org.mate.caja.desktop volumes-visible false
```

`org.mate.background show-desktop-icons` 总开关保持用户设置（开发机当前为 `true`），
因此桌面上的文件/文件夹仍由 Caja 显示，只是不再出现上述系统快捷图标。
也可以直接运行 `mate-tweak` → 桌面，重新勾选需要的图标。

## Caja 工具栏

Caja 的“后退 / 前进”按钮标签由 `GtkUIManager` 创建的 toolbutton 承担。
UI XML 中的 toolitem 名称会成为 GTK widget 名，所以可以直接用用户级 GTK CSS
隐藏这两个按钮的文字，并移除旁边的历史下拉箭头，不需要重新编译 Caja，也不必
修改全局工具栏样式：

```css
/* ~/.config/gtk-3.0/gtk.css，由 scripts/apply-mate.sh 幂等追加 */
toolbar #Back label,
toolbar #Forward label {
    font-size: 0;
    min-width: 0;
    min-height: 0;
    padding: 0;
    margin: 0;
}
```

“后退历史 / 前进历史”箭头是 `GtkMenuToolButton` 内部的一个 `GtkMenuButton`
（CSS 节点 `button.popup`），tooltip 由 Caja 的 navigation action 设置。只移除这个
箭头按钮，保留主按钮和键盘快捷键：

```css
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
```

- 标签和箭头之外，Back/Forward 主按钮、快捷键和“转到”菜单里的历史列表都保留；
- 箭头图标是 16px 的 `GtkImage`；GTK CSS 不支持 `display:none`，所以用 `opacity:0` 配合负 margin 折叠它占用的宽度，否则工具栏会留下空位；
- 不使用 `org.mate.interface toolbar-style=icons`，因为那会隐藏所有 MATE 应用工具栏的标签；
- GTK 不会在运行中重新加载用户 `gtk.css`，重启 Caja 或重新登录后生效（`caja --quit` 后再次启动也可）；
- 已在 Caja 1.26.4 实测。

## 触摸板

`apply-mate.sh` 默认开启 MATE 触摸板的自然滚动和水平滚动：

```bash
gsettings set org.mate.peripherals-touchpad natural-scroll true
gsettings set org.mate.peripherals-touchpad horizontal-two-finger-scrolling true
gsettings set org.mate.peripherals-touchpad horizontal-edge-scrolling true
```

这样 Podium 启动台可以接收横向滚动事件并左右翻页。MATE 默认关闭自然滚动和这两项
水平滚动。`apply-mate.sh` 同时开启轻点点击（`tap-to-click`）：
`gsettings set org.mate.peripherals-touchpad tap-to-click true`，其余行为可用
`mate-control-center` → 鼠标 → 触摸板调整。

### 三指手势（Compiz Scale，可选层）

三指手势属于 **Compiz 可选层**，默认不安装；`./scripts/install.sh --compiz` 会调用
`scripts/install-compiz-gestures.sh`，单独启用 Compiz 层时也运行该脚本。它安装
`fruit-gestures` systemd 服务：以桌面用户运行，通过 `SupplementaryGroups=input`
读取触摸板（`bcm5974`）的 libinput 手势。

- 三指上滑：Compiz Scale 未激活时发送 F3 打开窗口总览；
- 三指下滑：Scale 已激活时发送 Escape 退出；
- Compiz 未运行时手势不做任何事（与 F3 在未装 Compiz 时无效果一致）；
- 方向阈值默认 8（环境变量 `FRUIT_SWIPE_THRESHOLD` 可调）；服务日志 `journalctl -u fruit-gestures`；
- 触摸板设备优先选名称含 `bcm5974` 的节点，可用环境变量 `FRUIT_TOUCHPAD_DEVICE` 强制指定；
- 仅 Compiz 层安装时安装；卸载用 `scripts/install-compiz-gestures.sh --uninstall`。

## 全局菜单（AppMenu）

- 前端：`mate-applet-appmenu`（Debian 包，vala-panel-appmenu 的 MATE 版，in-process applet，iid `AppmenuAppletFactory::AppmenuApplet`）；
- GTK 导出：`appmenu-gtk3-module`（GTK3）+ `appmenu-registrar`（`com.canonical.AppMenu.Registrar` 服务）；
- `appmenu-registrar` 不会随 GTK 模块自动激活，`apply-mate.sh` 会拉起它并写 `~/.config/autostart/appmenu-registrar.desktop`；
- GTK3 模块通过 `~/.config/gtk-3.0/settings.ini` 的 `gtk-modules=appmenu-gtk-module` 加载（`apply-mate.sh` 合并写入）；
- XSettings 开关：
  ```bash
  gsettings set org.mate.interface gtk-shell-shows-app-menu true
  gsettings set org.mate.interface gtk-shell-shows-menubar true
  ```
- 对齐：`apply-mate.sh` 会向 `~/.config/gtk-3.0/gtk.css` 合并一条只作用于 appmenu menubar 的规则：
  ```css
  menubar.-vala-panel-appmenu-private {
      font-family: "Noto Sans CJK SC", "Inter", sans-serif;
  }
  ```
  原因：app 标题是纯 Latin（Inter），中文菜单项会回退到 Noto Sans CJK，两者字体基线相差 1 px；
  让整个 appmenu menubar 统一首选 Noto Sans CJK 后，中英文界面的标题与菜单项基线一致。
- 通知区：`org.mate.panel enable-sni-support true` 之后，fcitx5 等 StatusNotifierItem 才会出现在时钟左侧（X11 下 MATE 1.27 的通知区会带一个小的折叠/菜单按钮）；通知区图标通过 `-NaTrayApplet-icon-size: 16px` 固定为 16px（见 `install-themes.sh` 的主题 CSS 补丁），避免 fcitx5 的 `input-keyboard-symbolic` 在 28px 面板里以 24px 渲染；

验证：打开 `pluma` 这类 GTK3 应用，菜单栏应显示在顶部面板；若仍在窗口内：

```bash
pgrep -a appmenu-registr
gsettings get org.mate.interface gtk-shell-shows-app-menu
grep gtk-modules ~/.config/gtk-3.0/settings.ini
```

## Chromium

Chromium 156 在 Debian 13 上，如果 `appmenu-gtk-module` 同时从
`~/.config/gtk-3.0/settings.ini`（或 XSettings `/Gtk/Modules`）加载，会在启动时
直接段错误；只通过 `GTK_MODULES` 环境变量加载一次则正常。

如果系统里已有 `/usr/bin/chromium`，安装器会通过 `scripts/install-chromium-wrapper.sh`
安装：

- `/usr/local/bin/chromium` wrapper：
  - 使用私有 `XDG_CONFIG_HOME`（`$XDG_RUNTIME_DIR/chromium-gtk-config`），里面只链接
    其它 GTK 配置，**排除 `settings.ini`**；
  - 设置 `GTK_MODULES=appmenu-gtk-module`，不重复加载全局菜单模块；
  - 保留用户正常 profile `~/.config/chromium`；
  - 内存小于 2.5 GiB 时额外加 `--renderer-process-limit=2 --disable-features=BackForwardCache`；
  - 使用中文界面 `--lang=zh-CN`。
- `/usr/local/share/applications/chromium.desktop`：桌面菜单/Plank/Podium 通过 wrapper 启动，
  `Exec=/usr/local/bin/chromium %U`；
- 安装器先装 wrapper 再启动 Dock/Podium；如果已安装 Chromium，Dock 的 Chromium 固定项也指向
  wrapper 桌面文件（不会使用 `/usr/share/applications/chromium.desktop` 的 `/usr/bin/chromium`）；
- 默认关闭“使用系统标题栏和边框”：安装器把
  `/etc/chromium/master_preferences` 的 `browser.custom_chrome_frame` 合并为 `true`；
- 默认外观使用 GTK：同一份 master preferences 写入
  `extensions.theme.system_theme = 1`（0=Classic，1=GTK，2=Qt），
  对应设置页“外观 → 主题 → 使用 GTK”。
- 两份默认值来自 `configs/chromium/master-preferences.json`。Chromium 只在首次创建
  profile 时应用 master preferences，已有 profile 不会被自动改写；开发机现有 profile
  已经是 `custom_chrome_frame=true` 且 `system_theme=1`。

这样普通 GTK 应用仍从 `settings.ini` 加载全局菜单模块，Chromium 只走 `GTK_MODULES`，
两者不会重复加载。验证：

```bash
command -v chromium          # 应为 /usr/local/bin/chromium
chromium --user-data-dir=/tmp/chromium-test --no-first-run \
  --no-default-browser-check file:///tmp/chromium-test.html
```

若 Chromium 是之后才安装的，重新运行 `sudo ./scripts/install-chromium-wrapper.sh`
（或再次运行安装器）即可。

## 时钟

MATE 的时钟只支持单行，没有 XFCE 的“日期在上、时间在下”双排配置。
本项目用自定义 strftime：

```bash
gsettings set "org.mate.panel.applet.clock:/org/mate/panel/objects/clock/prefs/" format "'custom'"
gsettings set "org.mate.panel.applet.clock:/org/mate/panel/objects/clock/prefs/" custom-format "'周%a %m月%d日 %H:%M'"
```

英文时钟：`FRUIT_SHELL_CLOCK=en ./scripts/apply-mate.sh`。

## 窗口装饰（Marco）

- EasySur v1.2.1 带 `metacity-1/metacity-theme-1.xml` 与 `metacity-theme-3.xml`（Marco 读 Metacity 主题）；
- v1.2.1 修复了 `metacity-theme-3.xml` 的标题栏渐变高度（`title_height` → `height`，Marco 1.26 优先加载 theme-3）；
- 左三键：`button-layout='close,minimize,maximize:'`；
- 标题栏字体 `Inter Bold 10`；合成器 `compositing-manager true`。

```bash
gsettings set org.mate.Marco.general theme 'EasySur-Light'
gsettings set org.mate.Marco.general button-layout 'close,minimize,maximize:'
```

### 可选 Compiz 层

默认仍使用 Marco。若显式启用 Compiz 可选层（`./scripts/install.sh --compiz` 或先运行 `sudo ./scripts/install-compiz.sh` 再运行 `./scripts/apply-compiz.sh`），窗口管理器和装饰器会切到 Compiz + 本项目修补的 `gtk-window-decorator`；标题栏按钮、Grid 贴靠、最大化 Zoom、菜单动画和窗口输入事件仍保持本项目的 MATE 主题外观。详见 [10-compiz.md](10-compiz.md)。

## 快捷键

| 快捷键 | 动作 | 实现 |
|---|---|---|
| `Print` | 全屏截图 | `mate-screenshot` |
| `Shift+Print` | 区域截图 | `mate-screenshot --area` |
| `Ctrl+Alt+T` | 终端 | `mate-terminal` |
| `Super+L` | 锁屏 | MATE 默认 `mate-screensaver-command --lock` |

**不要绑定 `Super` 单键**：Podium 的 `Super+Space` 用 XGrabKey，多的 Super grab 会让启动台收不到按键。

## 终端（mate-terminal）

`apply-mate.sh` 写入 `org.mate.terminal.profile` 的默认 profile，与 XFCE 项目线的
`configs/xfce4/terminal/terminalrc` 保持同一套外观：

| 项 | 值 |
|---|---|
| 字体 | `Cascadia Code 10`（未安装则 `Monospace 10`）；关闭“使用系统等宽字体” |
| Shell | `use-custom-command=true`、`custom-command=zsh`、`login-shell=true`（即 `configs/mate/terminal-default.dconf`，来自目标机当前 default profile 的 dconf 导出） |
| 颜色 | 前景 `#e6e6e6` / 背景 `#1e1e1e`，同一套 16 色 ANSI 调色板；关闭“使用主题颜色” |
| 尺寸 | 90×24 |
| Shell | **zsh**（`install-zsh.sh` 安装并 `chsh` 切换；`~/.zshrc` 含 autosuggestions/syntax-highlighting 与 nvm 块；mate-terminal profile 不写死自定义命令，新窗口即 zsh） |

```bash
TP='org.mate.terminal.profile:/org/mate/terminal/profiles/default/'
gsettings set "$TP" font "'Cascadia Code 10'"
gsettings set "$TP" use-system-font false
gsettings set "$TP" foreground-color '#E6E6E6E6E6E6'
gsettings set "$TP" background-color '#1E1E1E1E1E1E'
```

## Apple 键盘映射（keyd + xbindkeys）

检测到 Apple 内置键盘时（或 `--keyboard`），安装器会装 `keyd`、`xbindkeys`、`rofi`：

| 键 | 功能 | 实现 |
|---|---|---|
| F1 / F2 | 屏幕亮度减 / 加 | 系统原有，不动 |
| F3 | 窗口总览（Compiz Scale 窗口检视，可选层） | Compiz Scale 的 `initiate_key = F3`（`key_bindings_toggle = true`，切换式）；Apple 键盘的 `XF86LaunchA` 由 `commands` 插件转发为 F3；未安装/未运行 Compiz 时无效果 |
| F4 | 直接打开 Podium 启动台 | xbindkeys → `~/.local/bin/podium-x11 gui` |
| F6 / F7 / F8 | 上一首 / 播放暂停 / 下一首 | 系统原有，不动 |
| F9 / F10 / F11 | 静音 / 音量减 / 音量加 | keyd → `mute` / `volumedown` / `volumeup` |
| Caps Lock | 中英文切换 | keyd → `Ctrl+Alt+Shift+F12` → xbindkeys → `fcitx5-remote -t` |
| 左 Command | Ctrl | keyd → `layer(control)` |

- keyd 是按键映射守护进程，不负责启动桌面命令；F4/CapsLock 的组合交给 xbindkeys。
- 右上触发角在 Compiz 配置里设为空（`as_initiate_edge = `，默认关闭）；F3 由 Compiz Scale 的 `as_initiate_key = F3` 直接触发窗口总览，`as_key_bindings_toggle = true` 让 F3 成为切换键（再按一次或按 Esc/选择窗口关闭）。Apple 键盘在 `fnmode=3` 下物理 F3 发出 `XF86LaunchA`，由 Compiz 的 `commands` 插件转发为 `xdotool key F3`；标准键盘直接发 F3。**keyd 不映射 F3**，所以未安装 Compiz 层时 F3 不会有任何 Compiz 效果。
- CapsLock 由 keyd 转成专用组合（X11 下直接抓 `Caps_Lock` 不稳定），再由 xbindkeys 调用
  `fcitx5-remote -t`，不再切换大小写锁定。
- keyd 配置在 `/etc/keyd/default.conf`（`[ids] *` 并排除 `Video Bus` `0019:0000:0006`）；
  xbindkeys 配置在 `~/.xbindkeysrc`，自启动在 `~/.config/autostart/xbindkeys.desktop`（`OnlyShowIn=MATE;`）。
- 非 Apple 键盘的机器默认不安装（`--no-keyboard` 可显式跳过）；`[ids] *` 会抓所有键盘，
  所以不要在非 Apple 机器上强制启用。

## Dock

Plank Reloaded（官方预编译 `.deb`），底部居中，48 px，关闭悬停放大；Fruit-Light / Fruit-Dark 原创主题。详见 [04-dock.md](04-dock.md)。

### BAMF 与神灯最小化

Compiz 的 Magic Lamp（神灯）最小化依赖窗口的 `_NET_WM_ICON_GEOMETRY` 属性；该属性由
Plank Reloaded 通过 BAMF（`bamfdaemon`）更新。登录或会话重启时 `bamfdaemon` 可能早于
X 授权就绪而失败，并触发 systemd 启动频率限制，导致 Plank 拿不到 matcher、最小化只能
缩到鼠标指针。`install-dock.sh` 会安装用户 drop-in
`~/.config/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf`，先等待 X 可用再启动并
放宽重试。若仍遇到，可执行：

```bash
systemctl --user reset-failed bamfdaemon && systemctl --user start bamfdaemon
pkill -x plank; plank >/dev/null 2>&1 &
```

然后确认窗口已有 `_NET_WM_ICON_GEOMETRY`（`xprop -id <窗口> _NET_WM_ICON_GEOMETRY`）。

