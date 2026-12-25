# Legacy Fruit Shell — MATE 风味

给 2011 年及更早的 MacBook（以及任意 MATE / Debian 系机器）用的、macOS 风格但**完全自由**的 MATE 桌面：
EasySur 窗口主题、WhiteSur 图标、Plank Reloaded Dock、AppMenu 全局菜单、主题切换面板小程序。
另有一个**默认关闭的可选 Compiz 层**：纯 Zoom 最大化动画、Grid 侧半屏和修补后的标题栏输入处理，见 [docs/10-compiz.md](docs/10-compiz.md)。

**不含任何 Apple 壁纸、Windows 字体、SF Pro 或没有许可证的第三方主题。**

![Light desktop](assets/screenshots/desktop-light.png)
![Dark desktop](assets/screenshots/desktop-dark.png)
![Apple menu + AppMenu](assets/screenshots/applications-menu.png)
![Theme widget menu](assets/screenshots/theme-widget-menu.png)
![Theme widget menu (dark)](assets/screenshots/theme-widget-dark.png)

## 一条命令安装

在带 MATE 桌面的 Debian / Ubuntu / Mint 桌面上，以普通用户运行：

```bash
curl -fsSL https://amonisachicken.github.io/legacy-fruit-shell-mate-flavor/install.sh | sh
```

安装器会：

1. 检查 Debian 系 + MATE；
2. 克隆仓库到 `~/.local/share/legacy-fruit-shell-mate-flavor`；
3. 用 apt 安装 fcitx5、MATE 组件、`mate-tweak`、`mate-applet-appmenu`、`appmenu-gtk3-module`、`appmenu-registrar`、面板小程序编译依赖等；
4. 从上游下载 EasySur v1.2.1（GTK + Metacity/Marco，MIT）和 WhiteSur 图标（GPL-3.0）；
5. 安装壁纸资产（仅安装，不设定默认）、Fruit Plank 主题、Caja / MATE 控制中心图标覆盖、主题切换面板小程序与面板布局；
6. 如果系统已有 Chromium，安装 `/usr/local/bin/chromium` wrapper 与桌面覆盖，避免全局菜单模块重复加载导致 Chromium 段错误，并把新 profile 默认设为：关闭“使用系统标题栏和边框”、外观使用 GTK；
7. 安装 Plank Reloaded 官方预编译包，并可选安装 Podium X11（Apache-2.0，仅 x86_64）；Dock 的 Chromium 固定项指向 wrapper；
   检测到 Apple 键盘时安装 **keyd + xbindkeys** 映射（F3 窗口总览、F4 Podium、F9–F11 音量、左 Command→Ctrl、CapsLock 中英文切换）；
   安装触摸板三指手势服务 **fruit-gestures**（三指上滑打开窗口总览、下滑退出）；
   安装 **zsh**（+ autosuggestions/syntax-highlighting 插件）、注入 `~/.zshrc` 并把登录默认 shell 切到 zsh，mate-terminal 新窗口即用 zsh；
   另可选安装 **neovim 配置 + Lazy 插件树**、**terminal wrapper**、**Chromium/Firefox 策略**、**Maple Mono 字体**、**TLP/mbpfan** 与 **DNS 锁定**；
8. 应用桌面布局（gsettings / dconf），并启用全局菜单模块与 SNI 托盘。

需要输入一次 sudo 密码。安装完成后注销/重新登录一次，让 `/etc/environment` 与自启动项完全生效。

### 可选参数

```bash
# 深色主题
curl -fsSL https://.../install.sh | sh -s -- --dark

# 不要 Dock / 不要输入法 / 再自己应用
curl -fsSL https://.../install.sh | sh -s -- --no-dock --no-fcitx --no-apply

# 可选 Compiz 层（当前仅 Debian 12/13 的 Compiz 0.8.18）
curl -fsSL https://.../install.sh | sh -s -- --compiz
```

也支持 `--compiz --no-apps --no-themes --no-wallpapers --no-panel-plugin --dry-run`。

`--keyboard` 强制安装 Apple 键盘映射，`--no-keyboard` 跳过；不指定时按是否检测到 Apple 内置键盘自动决定。
`--no-zsh` 保留现有登录 shell，不安装 zsh 配置。新增可选开关：`--no-nvim`、
`--no-terminal-wrapper`（`--terminal-desktop` 才启用 desktop 覆盖）、`--no-browser-policies`、
`--no-maple`（`--maple-source <目录>` 指定本地字体目录）、`--no-power`、`--no-dns-lock`、`--no-gestures`。

Compiz 层默认不安装、不启用。它使用 MATE 会话直接启动 Compiz（不依赖 Fusion Icon），提供纯 Zoom 的最大化/还原动画、Grid 贴靠和修补后的标题栏事件窗口。Ubuntu 24.04 / Mint 22 的 Compiz 0.9 目前不受支持，安装脚本会明确拒绝。详见 [docs/10-compiz.md](docs/10-compiz.md)。

## 特性

- Caja：前进/后退按钮只显示图标，并移除旁边的历史下拉箭头（用户级 GTK CSS，无需修改源码）。

| 组件 | 说明 |
|---|---|
| 顶部面板 | 28 px；全局菜单；80% 不透明背景，浅色模式浅底黑字/深色模式深底白字；Apple 图标与文字/图标随主题换色；右侧顺序为通知区 → 时钟 → 主题切换 → 电源 |
| 主题切换 | 时钟旁月亮/太阳小程序：左键切换 EasySur 浅/深色（不重建面板，面板文字/图标与 Apple 图标一起更新）；右键打开外观设置；壁纸不随主题切换 |
| 触摸板 | 默认开启自然滚动、两指/边缘水平滚动与轻点点击（tap-to-click）；Podium 启动台可用横向滚动翻页；**三指上滑打开 Compiz 窗口总览、三指下滑退出**（`fruit-gestures` systemd 服务，详见 [docs/02-desktop.md](docs/02-desktop.md)） |
| 桌面图标 | 默认隐藏主文件夹、计算机、网络、回收站、挂载卷等系统图标；可用 MATE Tweak 调整 |
| Dock | Plank Reloaded（官方预编译 `.deb`，不编译），Fruit-Light / Fruit-Dark 原创主题，底部居中 48 px，关闭悬停放大 |
| 启动台 | Podium X11 v0.1.3，`Super+Space`（可选）；读取 MATE 当前壁纸 |
| 窗口 | EasySur-Light / Dark，Marco 读 Metacity 主题，左侧红黄绿按钮 |
| 可选 Compiz 层 | Compiz 0.8.18 + 自定义装饰器 + maximizezoom 插件；默认不安装，`--compiz` 启用 |
| 图标 | WhiteSur / WhiteSur-light / WhiteSur-dark（GPL-3.0）|
| 壁纸 | 完全由 MATE 桌面设置决定；项目只附带 6 张壁纸资产（仅安装，不设默认）|
| 字体 | Inter、Noto Sans CJK；Cascadia Code 可选 |
| 输入法 | fcitx5 + 拼音/云拼音；`org.mate.interface gtk-im-module=fcitx` |
| 全局菜单 | `mate-applet-appmenu`（面板小程序）+ `appmenu-gtk3-module`（GTK3）+ `appmenu-registrar`；Chromium 通过专用 wrapper 加载模块 |
| 终端 | mate-terminal 默认 profile：`configs/mate/terminal-default.dconf`（Cascadia Code 10、深色底 `#1e1e1e`、90×24、16 色；`use-custom-command=true`、`custom-command=zsh`、`login-shell=true`）；默认 shell 为 **zsh**（`~/.zshrc` + 两个插件，nvm 块兼容） |
| 编辑器 | Neovim 配置 `configs/nvim/` + 离线 Lazy 插件树 `cache/nvim-lazy/lazy.tar.zst`（7 个插件，SHA256 校验） |
| 工具 | `/usr/local/bin/macbook-terminal-run` 终端包装（Podium `Terminal=true` 条目用，desktop 覆盖默认关闭） |
| 浏览器策略 | Chromium/Chrome/Firefox 的主页、百度搜索、`DnsOverHttpsMode=off`、zh-CN |
| 字体 | Inter、Noto Sans CJK；Cascadia Code 可选；**Maple Mono NF CN**（SIL OFL 1.1，4 个核心字重，`--all` 全 16 个） |
| 电源/风扇 | TLP 默认配置（`/etc/tlp.d/50-fruit-shell.conf`）；Apple 机器装 mbpfan（58/74/86） |
| DNS | `lock-dns.sh`：`/etc/resolv.conf` 静态 180.76.76.76 + 8.8.8.8，NetworkManager `dns=none` |
| 键盘映射 | keyd（F9–F11 音量、左 Command→Ctrl、CapsLock→`Ctrl+Alt+Shift+F12`）+ Compiz Scale（F3 打开窗口总览，切换式）+ xbindkeys（F4 打开 Podium、组合键切 fcitx5）；检测到 Apple 键盘才装 |

## 非自由内容策略

以下内容**不进入仓库，也不由安装器下载**：

- Apple 的 Mojave / macOS 壁纸（版权归 Apple）；
- Microsoft Windows 字体（只允许在授权设备上使用）；
- SF Pro（不可再分发）；
- `x64Bits/plank-themes`（上游没有许可证，本项目改用自己写的 Fruit-Light / Fruit-Dark）；
- 任何预编译的第三方二进制由安装器从各自官方 release 下载并校验 SHA256（Podium X11、Plank Reloaded）；

详见 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) 和 [docs/09-dependencies.md](docs/09-dependencies.md)。

## 依赖结构

```text
我们的代码（MIT）
├── MATE 配置 / 面板布局 / 脚本
├── 主题切换面板小程序（C）
├── Fruit Plank 主题（原创）
├── 可选壁纸资产（不设默认，不随主题切换）
└── Caja / MATE 控制中心 / Apple 菜单图标（WhiteSur 衍生，GPL-3.0）

安装时获取（自由许可）
├── EasySur v1.2.1（GTK + Metacity）MIT
├── WhiteSur-icon-theme 2026-09-10  GPL-3.0
├── Podium X11 v0.1.3              Apache-2.0（可选，仅 x86_64）
├── Plank Reloaded 0.11.179        GPL-3.0（官方 .deb）
├── MATE / fcitx5                  GPL/LGPL（apt）
└── Compiz 0.8.18（可选）          GPL/LGPL（apt；装饰器/插件源码随仓库，安装时编译）
```

## 目录

```text
install.sh                  # curl | sh 入口
scripts/                    # 安装、应用、主题切换
configs/mate/fruit.layout   # 面板布局定义
configs/mate/apps/          # Caja / MATE 控制中心 desktop 覆盖
configs/plank/themes/       # Fruit Plank 主题
configs/icons/              # Caja / MATE 控制中心图标覆盖
configs/fcitx5/             # 输入法配置
configs/zsh/zshrc           # 维护用 zsh 配置
configs/mate/terminal-default.dconf  # mate-terminal 默认 profile（dconf 导出）
configs/nvim/               # Neovim 配置
configs/desktop/macbook-terminal-run # 终端包装器
configs/desktop/fruit-gestures # 触摸板三指手势守护脚本
configs/browsers/           # Chromium/Chrome/Firefox 策略
configs/fonts/              # Maple Mono 元数据与 SHA256
configs/power/              # TLP / mbpfan 默认配置
configs/dns/                # resolv.conf / NetworkManager DNS 锁定
configs/keyd/default.conf   # Apple 键盘映射（keyd）
configs/xbindkeys/          # xbindkeys 自定义按键
configs/autostart/          # xbindkeys 自启动
configs/systemd/            # systemd 服务模板（fruit-gestures）
configs/compiz/             # 可选 Compiz profile
compiz/                     # 可选 Compiz 层的 gwd / maximizezoom 源码
panel-applet/src/           # C 写的 MATE 主题切换小程序
panel-applet/*.mate-panel-applet
panel-applet/*.service      # D-Bus 激活文件
assets/wallpapers/          # 自由壁纸
assets/screenshots/         # MATE 桌面截图
container/                  # podman 开发/测试容器（Debian 13 + MATE）
docs/                       # 安装、桌面、Dock、输入法、机型、排错、依赖
```

## 手动安装 / 开发

```bash
git clone https://github.com/amonisachicken/legacy-fruit-shell-mate-flavor.git
cd legacy-fruit-shell-mate-flavor
./scripts/install.sh --dry-run
./scripts/install.sh
```

单独步骤：

```bash
sudo ./scripts/install-apps.sh
sudo ./scripts/install-themes.sh
sudo ./scripts/install-wallpapers.sh
./scripts/install-panel-applet.sh
./scripts/install-dock.sh
./scripts/install-fcitx5.sh
./scripts/apply-mate.sh --mode light

# 可选 Compiz 层
sudo ./scripts/install-compiz.sh
./scripts/apply-compiz.sh
```

### 容器内测试

仓库自带一套 Debian 13 + MATE 的 podman 测试环境（见 [container/README.md](container/README.md)）：

```bash
cd container
./build.sh && ./up.sh
./test-install.sh        # 以 pantheon 用户启动会话并跑安装
./shot.sh /tmp/mate.png  # 截图到宿主机
```

## 已知限制

- 目标：Debian 12+ / Ubuntu 24.04+ / Linux Mint 22+，MATE 1.26+，X11，x86_64；
- 全局菜单依赖 `appmenu-gtk3-module`：只对 GTK3 应用自动生效；
- 若已安装 Chromium，安装器会安装 `/usr/local/bin/chromium` wrapper，让 Chromium 只通过 `GTK_MODULES` 加载全局菜单模块（见 docs/02-desktop.md）；如果 Chromium 是之后才装的，需要重新运行 wrapper 安装脚本；
- `fcitx5-frontend-qt6`、Cascadia Code 等是可选包，缺失时安装器会跳过；
- Podium 只有 x86_64 预编译包，其他架构会跳过启动台，Dock 仍可用；
- Compiz 可选层目前只支持 Compiz 0.8.18（Debian 12/13）；不支持 Ubuntu 24.04 / Mint 22 的 Compiz 0.9；
- Compiz 层不使用 Fusion Icon / Emerald，通过 MATE 会话的 `windowmanager` 设置启动；
- 老机器的 Broadcom Wi-Fi、AMD GPU、摄像头等硬件驱动不在本项目范围内。

## 许可

本项目脚本、配置、原创 Plank 主题、壁纸和面板小程序：MIT。
WhiteSur 图标及图标覆盖衍生：GPL-3.0。
可选 Compiz 层的 `gtk-window-decorator` 源码：LGPL-2.0-or-later（含部分 GPL-2.0-or-later 的 fvwm2 代码）；
`maximizezoom` 插件：GPL-2.0-or-later。许可全文见 `LICENSES/`。
上游组件的许可见 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。
