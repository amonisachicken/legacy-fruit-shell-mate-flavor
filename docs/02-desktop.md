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
水平滚动。轻点等其他行为沿用 MATE 默认值；可用 `mate-control-center` → 鼠标 → 触摸板调整。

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

## Dock

Plank Reloaded（官方预编译 `.deb`），底部居中，48 px，关闭悬停放大；Fruit-Light / Fruit-Dark 原创主题。详见 [04-dock.md](04-dock.md)。
