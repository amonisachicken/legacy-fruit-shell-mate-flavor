# Compiz 可选层

默认安装仍然使用 **MATE 自带的 Marco**。Compiz 是独立的可选层，只有显式传入 `--compiz` 或单独运行对应脚本才会安装、启用。

## 支持范围

- 目前只支持 **Compiz 0.8.18**，即 Debian 12（bookworm）和 Debian 13（trixie）提供的版本；
- MATE 1.26+、X11 会话；
- 不影响系统自带包 `/usr/bin/gtk-window-decorator`，自定义版本安装到 `/usr/local/bin/gtk-window-decorator`；
- 不使用 Fusion Icon、Emerald 或 Compiz 0.9 插件。MATE 会话通过 `org.mate.session.required-components windowmanager=compiz` 直接启动 Compiz；
- Ubuntu 24.04 / Linux Mint 22 提供的是 Compiz 0.9（不同插件 ABI 和装饰器源码）。当前 `install-compiz.sh` 会检测候选版本并**拒绝安装**，不会留下半可用状态。

## 安装与启用

### 随主安装器安装

```bash
./scripts/install.sh --compiz
```

`--compiz` 会在基础层之外：

1. 安装 Compiz 0.8.18 运行和构建依赖（含 `xdotool`，供 F3 转发用）；
2. 从仓库源码编译并安装自定义 `gtk-window-decorator`；
3. 编译并安装 `maximizezoom` Compiz 插件；
4. 安装 **fruit-gestures** 三指手势 systemd 服务（`scripts/install-compiz-gestures.sh`）；
5. 在 `apply-mate.sh` 之后写入本项目的 Compiz profile（含 Scale 的 F3 绑定、`commands` 插件把 Apple 键盘的 `XF86LaunchA` 转发为 F3），安装保证神灯最小化落到 Dock 的 bamfdaemon 用户 drop-in，并把 MATE 的窗口管理器切到 Compiz。

F3 完全由 Compiz 层处理：未安装 Compiz 层时 keyd/xbindkeys 不映射 F3，Apple 键盘的物理 F3
（`XF86LaunchA`）和标准键盘的 F3 都不会触发任何项目行为。

安装完成后必须**注销并重新登录**，MATE 会话才会启动 Compiz。

如果同时传入 `--no-apply`，或当前没有 `DISPLAY`，安装器只会安装包、二进制和手势服务，不会写入 profile / 切换会话窗口管理器。之后手动执行：

```bash
./scripts/apply-compiz.sh
```

### 已安装基础层后单独启用

```bash
sudo ./scripts/install-compiz.sh
./scripts/install-compiz-gestures.sh
./scripts/apply-compiz.sh
```

三条命令都幂等。第一条重复执行只会重新安装依赖和编译二进制；第二条安装/更新手势服务；
第三条会备份并覆盖已存在的 Compiz profile。`install-compiz-gestures.sh` 会检查 Compiz 层是否已安装。

### 回退到 Marco

```bash
gsettings set org.mate.session.required-components windowmanager marco
```

然后注销并重新登录。Compiz 的包、profile 和自定义二进制会保留，只是不再启动。

## 包含内容

### Compiz profile

`configs/compiz/compizconfig/Default.ini` 由 `apply-compiz.sh` 安装为：

`~/.config/compiz/compizconfig/Default.ini`

同时写入 `config`（`profile = Default; integration = true`）。会备份原来不同的 `Default.ini` / `config` 为 `*.fruit-backup.<时间戳>`。

配置包含：

- 可用插件列表：`move;switcher;decoration;regex;resize;glib;maximumize;scale;mousepoll;matecompat;focuspoll;place;animation;grid;maximizezoom`；
- Grid：左侧/右侧为半屏，上边最大化，下边最小化/还原（具体动作由配置中的 edge action 决定）；
- Animation：普通窗口 Open/Close/Maximize 使用 Zoom，菜单/弹出菜单的 Open/Close 行改为 `animation:None`，避免菜单淡入淡出；`s0_close_matches` 把 `Dialog` / `ModalDialog` 排除在关闭动画之外，因为 Compiz 0.8.18 在部分环境（也包括 Xvfb 测试容器）关闭这类窗口时会崩溃。普通窗口仍保留 Zoom 关闭动画；
- `maximizezoom`：完整最大化/还原时播放 280 ms 的纯 Zoom 动画；
- Scale：窗口总览（`as_initiate_key = F3`、`as_key_bindings_toggle = true`，F3 为切换键）；右上触发角默认禁用（`as_initiate_edge = `）；`commands` 插件把 Apple 键盘的 F3（`XF86LaunchA`）转发为 `xdotool key F3`，标准键盘直接 F3；三指上/下滑由 `fruit-gestures` 服务发送 F3/Escape（见 `docs/02-desktop.md`）；
- Decoration：`/usr/local/bin/gtk-window-decorator --replace`。

### 自定义 gtk-window-decorator

源码在 `compiz/gtk-window-decorator/gtk-window-decorator.c`，基于 Compiz 0.8.18（LGPL-2.0-or-later，部分 fvwm2 代码为 GPL-2.0-or-later），合入本项目在开发机上验证的修复：

- 标题栏 tap-to-drag / 双击：按下时不立即开始移动，超过阈值才移动，保留点按和轻触拖动；
- 非最大化窗口左侧按钮点击区与可见红黄绿按钮对齐；
- Grid 侧半屏（仅垂直最大化）不再把标题栏事件窗口塞到顶面板下；
- 标题栏事件窗口根据 Compiz 实际 `_NET_FRAME_EXTENTS` 与 Marco 主题几何的差值进行补偿，并监听该属性变化。这修复了不可缩放“关于”类小对话框的关闭按钮点击区偏移，同时不会把最大化窗口的按钮点击区推偏；
- 窗口按钮事件窗、标题栏事件窗和边缘 resize 事件窗的非最大化偏移修复。

源码和构建方式见 `compiz/README.md`。

### maximizezoom 插件

源码在 `compiz/maximizezoom/`。它是独立的 Compiz 0.8 插件，不依赖 Animation 插件；不需要额外源码下载。安装位置：

- `/usr/lib/compiz/libmaximizezoom.so`
- `/usr/share/compiz/maximizezoom.xml`

插件默认 280 ms，可在 CCSM 的 `maximizezoom` 设置里调整。调试时设置 `MAXIMIZEZOOM_DEBUG=1`，日志在 `/tmp/maximizezoom.log`。

### F3 窗口总览与触摸板手势

这两项都属于 Compiz 可选层：

- **F3**：Compiz profile 的 `[scale]` 绑定 `as_initiate_key = F3` 与
  `as_key_bindings_toggle = true`；`[commands]` 插件把 Apple 键盘的物理 F3
  （`XF86LaunchA`）转发为 `xdotool key F3`，标准键盘直接发 F3。keyd/xbindkeys 不参与。
  右上触发角在 profile 中置空（`as_initiate_edge = `）。
- **触摸板三指手势**：`scripts/install-compiz-gestures.sh` 安装 systemd 服务
  `fruit-gestures.service`（`configs/compiz/fruit-gestures` 与
  `configs/compiz/fruit-gestures.service`），以桌面用户身份（`SupplementaryGroups=input`）
  读取 bcm5974 的 libinput 手势：上滑 F3 打开窗口总览、下滑 Escape 退出。细节见
  `docs/02-desktop.md`。

### 神灯最小化与 bamfdaemon

Compiz 的 Magic Lamp（神灯）最小化依赖窗口属性 `_NET_WM_ICON_GEOMETRY`，该属性由
Plank Reloaded 通过 BAMF（`bamfdaemon`）更新。登录或会话重启时 `bamfdaemon` 可能早于
X 授权就绪而启动，报 `Authorization required... cannot open display: :0`，快速失败并触发
systemd start-limit；Plank 拿不到 BAMF matcher，窗口缺少图标几何，神灯最小化就只能缩到
鼠标指针。

Compiz 层通过 `apply-compiz.sh` 安装用户 drop-in
`~/.config/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf`：先循环等待
`xdpyinfo` 成功（最多 15 秒），并设置 `StartLimitIntervalSec=0`、`RestartSec=2`。随后
`daemon-reload`、`reset-failed`、`start bamfdaemon`。若仍遇到缩到指针，可执行：

```bash
systemctl --user reset-failed bamfdaemon && systemctl --user start bamfdaemon
pkill -x plank; plank >/dev/null 2>&1 &
```

并确认窗口已有 `_NET_WM_ICON_GEOMETRY`（`xprop -id <窗口> _NET_WM_ICON_GEOMETRY`）。
该 drop-in 由 `scripts/apply-compiz.sh` 安装，单独从基础层启用 Compiz 时也会一并安装；
`configs/compiz/bamfdaemon.service.d/` 是它的源文件。

## 安装器做了什么

`scripts/install-compiz.sh` 以 root 运行，会：

- 检查 apt 中 `compiz` 候选版本，必须是 0.8.18；
- 安装运行和构建依赖：`compiz`、`compiz-mate`、`compizconfig-settings-manager`、`compiz-plugins`、`compiz-plugins-main`、`compiz-plugins-extra`、`compiz-dev`、`build-essential`、`pkg-config`、`libmarco-dev`、`libwnck-3-dev`、`libdecoration0-dev`、`libgtk-3-dev`、`libglib2.0-dev`、`libcairo2-dev`、`libpango1.0-dev`、`libdbus-glib-1-dev`、`libxi-dev`、`libxrender-dev`、`libx11-dev`、`xdotool`；
- 直接编译 `gtk-window-decorator` 和 `maximizezoom`，不下载预编译第三方二进制；
- 安装自定义装饰器和插件，保留系统自带装饰器。

`scripts/apply-compiz.sh` 以桌面用户运行：安装 profile、备份旧 profile、设置会话窗口管理器。它不会在当前会话中强行替换窗口管理器，所以需要注销重登。

`scripts/install-compiz-gestures.sh` 以桌面用户运行（内部按需 sudo）：安装
`/usr/local/bin/fruit-gestures` 与 `/etc/systemd/system/fruit-gestures.service`
（`User=桌面用户`、`SupplementaryGroups=input`、`DISPLAY=:0`、`XAUTHORITY`）；
主安装器在 `--compiz` 时自动调用它，也可单独运行。

## 回退 / 卸载

1. 切回 Marco 并注销：

```bash
gsettings set org.mate.session.required-components windowmanager marco
```

2. 如果想保留已安装文件，只停用 Compiz，到此即可。手势服务可保留（Compiz 未运行时它不会发键），
   也可用 `./scripts/install-compiz-gestures.sh --uninstall` 移除。F3 不需要额外清理：
   keyd 不映射 F3，Apple 键盘的 `XF86LaunchA` 在 Compiz 未运行时无效果。

3. 彻底移除 Compiz 可选层（可选）：

```bash
# 先切回 Marco 并注销，卸载手势服务，再删除自定义文件
./scripts/install-compiz-gestures.sh --uninstall
# 可选：移除 Compiz 层安装的 bamfdaemon drop-in（保留也无害，Plank 的图标几何仍受益）
rm -f ~/.config/systemd/user/bamfdaemon.service.d/10-wait-for-x.conf
rmdir ~/.config/systemd/user/bamfdaemon.service.d 2>/dev/null || true
systemctl --user daemon-reload
sudo rm -f /usr/local/bin/gtk-window-decorator \
           /usr/lib/compiz/libmaximizezoom.so \
           /usr/share/compiz/maximizezoom.xml
rm -rf ~/.config/compiz
sudo apt remove compiz compiz-mate compizconfig-settings-manager \
                compiz-plugins compiz-plugins-main compiz-plugins-extra
sudo apt autoremove
```

不要删除 `marco`；它仍是默认窗口管理器。若机器上另外安装了 Fusion Icon 或其它 Compiz 自启动项，需要自行停用，否则它可能再次启动 Compiz。

4. 恢复原来的 Compiz 配置时，把 `~/.config/compiz/compizconfig/Default.ini.fruit-backup.*` 重命名为 `Default.ini` 即可；项目生成的备份保留在用户目录。

## 排错

- 注销后仍显示 Marco：`gsettings get org.mate.session.required-components windowmanager` 应为 `'compiz'`；确认 `compiz` 进程存在；
- Compiz 起不来：确认 `compiz --version` 是 0.8.18，并且 `/usr/local/bin/gtk-window-decorator` 可执行；看 `~/.xsession-errors` 或会话日志；
- 最大化没有 Zoom：确认当前 Compiz profile 是 `Default`，且 `[core]` 插件列表包含 `maximizezoom`；确认 `ccsm` 中有该插件；
- 神灯（Magic Lamp）最小化缩到鼠标指针而不是 Dock 图标：见“神灯最小化与 bamfdaemon”一节；`apply-compiz.sh` 安装的 drop-in 会等待 X 就绪，若仍失败按该节命令重启 `bamfdaemon` 与 Plank；
- 菜单淡入淡出：本层配置已把动画菜单行的 Open/Close 设为 `animation:None`；若手工改过，可在 CCSM → Animation 中把菜单/弹出菜单的 Open/Close 设回 None；
- 关闭按钮/按钮点击区偏移：重新运行 `sudo ./scripts/install-compiz.sh` 安装最新自定义装饰器，注销重登；只重启 Compiz 或 Fusion Icon 不会替换正在运行的 gwd；
- 需要重新构建：删除 `/usr/local/bin/gtk-window-decorator` 和插件后重新运行安装脚本即可；构建需要 `compiz-dev` 及 gwd 依赖（脚本会自动安装）；
- 关闭“关于”等对话框后窗口管理器退回 Marco：确认 profile 中保留 `s0_close_matches`，不要把 `Dialog` / `ModalDialog` 重新加入关闭动画；重新运行 `./scripts/apply-compiz.sh` 并注销重登；
- 重新安装只替换二进制和配置，不会重启当前 Compiz；若想立即使用新的 profile，需要注销重登（或自行重启窗口管理器）。

## 许可与来源

- `compiz/gtk-window-decorator/gtk-window-decorator.c`：Compiz 0.8.18 装饰器源码，LGPL-2.0-or-later；其中 `convert_property` 等代码来自 fvwm2，GPL-2.0-or-later（见 Debian 的 compiz copyright）；
- `compiz/maximizezoom/`：本项目编写的 Compiz 0.8 插件，GPL-2.0-or-later；
- 许可全文：`LICENSES/LGPL-2.0-or-later.txt`、`LICENSES/GPL-2.0-or-later.txt`；
- 汇总：`THIRD_PARTY_LICENSES.md`。
