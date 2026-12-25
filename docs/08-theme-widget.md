# 主题切换部件

## 是什么

一个 MATE 面板小程序（`panel-applet/src/fruit-theme-toggle.c`，C + GTK3 + libmatepanelapplet），
在顶栏显示月亮/太阳图标，负责切换 EasySur 浅色/深色。

## 行为

- **左键**：切换浅色/深色。图标、GTK 主题、Marco 主题、Plank 主题一起换；面板前景色、背景色与 Apple 图标也随主题更新；**不重启面板**（快速路径）；
- **右键**：弹出菜单 → “打开外观设置…”（`mate-appearance-properties`）；
- **工具提示**：显示当前模式；
- **壁纸**：完全不碰，始终跟随 MATE 桌面设置。

## 实现要点

- 读取当前模式：`gsettings get org.mate.interface gtk-theme`，含 `Dark` 即深色（直接 `g_spawn_command_line_sync`）；
- 同时监听 `org.mate.interface` 的 `changed::gtk-theme`，从脚本或外观设置切换主题时图标也会同步刷新；
- 后端脚本路径：`~/.config/fruit-shell/theme-ctl.path`，找不到回退 `~/.local/bin/fruit-theme-ctl`；
- 以 `/usr/bin/setsid` 启动后端，脱离面板进程组（完整 apply 可能重启面板，不脱离会被一起杀掉）；
- out-process applet 必须记得 `gtk_widget_show_all()`，否则子控件不显示（图标“消失”）；
- 面板通过 D-Bus **激活**该小程序：`org.mate.panel.applet.FruitThemeToggleAppletFactory`；
- 小程序注册：`MATE_PANEL_APPLET_OUT_PROCESS_FACTORY("FruitThemeToggleAppletFactory", PANEL_TYPE_APPLET, ...)`；
- 描述文件：`/usr/share/mate-panel/applets/fruit-theme-toggle.mate-panel-applet`
  （`[Applet Factory]` + `[FruitThemeToggle]`，`InProcess=false`）；
- D-Bus service：`/usr/share/dbus-1/services/org.mate.panel.applet.FruitThemeToggleAppletFactory.service`；
- 可执行文件：`/usr/libexec/mate-panel/fruit-theme-toggle-applet`。

## 安装

```bash
./scripts/install-panel-applet.sh
```

依赖：`build-essential`、`pkg-config`、`libgtk-3-dev`、`libmate-panel-applet-dev`。
同时安装面板布局 `/usr/share/mate-panel/layouts/fruit.layout` 和电源菜单 `fruit-power.desktop`。

## 快速路径与完整重载

`theme-ctl.sh toggle` → `toggle-theme.sh`：

1. 读当前主题，决定目标模式；
2. 检查 `org.mate.panel object-id-list` 含不含 `fruit-toggle`；
3. 含 → `apply-mate.sh --mode X --no-restart`（快速切换，面板不重建）；
4. 不含 → `apply-mate.sh --mode X`（重新应用布局并重启面板修复）。

## 排错

```bash
pgrep -a fruit-theme-toggle-applet
DISPLAY=:0 /usr/libexec/mate-panel/fruit-theme-toggle-applet   # 前台运行看报错
./scripts/theme-ctl.sh status
./scripts/theme-ctl.sh toggle
dconf dump /org/mate/panel/objects/fruit-toggle/
```

如果面板日志出现 `Failed to load applet ...`，先确认 D-Bus service 文件和 `.mate-panel-applet`
描述文件都已安装、且 `/usr/libexec/mate-panel/fruit-theme-toggle-applet` 可执行。
