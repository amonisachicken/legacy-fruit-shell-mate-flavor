# 依赖与许可证结构

## 分层

```text
我们的代码（MIT）
├── MATE 配置 / 面板布局 / 脚本
├── 主题切换面板小程序（C）
├── Fruit Plank 主题（原创）
├── 可选壁纸资产（不设默认、不随主题切换）
└── Caja / MATE 控制中心 / Apple 菜单图标（WhiteSur 衍生，GPL-3.0）

安装时获取（自由许可）
├── EasySur v1.2.1（GTK + Metacity）MIT
├── WhiteSur-icon-theme 2026-09-10  GPL-3.0
├── Podium X11 v0.1.3              Apache-2.0（可选，仅 x86_64）
├── Plank Reloaded 0.11.179        GPL-3.0（官方 .deb）
├── MATE / fcitx5                  GPL/LGPL（apt）
└── Compiz 0.8.18（可选）          GPL/LGPL（apt；装饰器与插件源码随仓库，安装时编译）
```

## apt 包（install-apps.sh）

核心：`libgtk-4-1`、`dconf-cli`、`gsettings-desktop-schemas`、`xdotool`、`wmctrl`、
`desktop-file-utils`、`hicolor-icon-theme`、`build-essential`、`pkg-config`、
`libgtk-3-dev`、`libmate-panel-applet-dev`、`curl`、`ca-certificates`、`git`、`xz-utils`、
`pavucontrol`、`fcitx5`、`fcitx5-chinese-addons`、`fcitx5-config-qt`、
`fcitx5-frontend-gtk3`、`fcitx5-frontend-gtk4`、`fonts-inter`、`fonts-noto-cjk`、
`mate-desktop-environment-core`、`mate-panel`、`marco`、`caja`、`mate-control-center`、
`mate-applet-appmenu`、`mate-utils`、`mate-screensaver`、`mate-terminal`、
`mate-power-manager`、`mate-notification-daemon`、`mate-system-monitor`、`mate-tweak`、
`featherpad`、`pluma`、`appmenu-gtk3-module`、`appmenu-registrar`、
`python3`、`python3-gi`、`gir1.2-gtk-3.0`。

可选：`fonts-cascadia-code`、`fonts-noto-color-emoji`、`fcitx5-frontend-qt5`、`fcitx5-frontend-qt6`。

## Compiz 可选层（仅 `--compiz`）

运行时：`compiz`、`compiz-mate`、`compizconfig-settings-manager`、`compiz-plugins`、
`compiz-plugins-main`、`compiz-plugins-extra`。

构建：`compiz-dev`、`build-essential`、`pkg-config`、`libmarco-dev`、`libwnck-3-dev`、
`libdecoration0-dev`、`libgtk-3-dev`、`libglib2.0-dev`、`libcairo2-dev`、`libpango1.0-dev`、
`libdbus-glib-1-dev`、`libxi-dev`、`libxrender-dev`、`libx11-dev`。

源码：`compiz/gtk-window-decorator`（LGPL-2.0-or-later；部分 fvwm2 代码 GPL-2.0-or-later）和
`compiz/maximizezoom`（GPL-2.0-or-later）。安装脚本在目标机器上编译，不下载预编译二进制。
当前只支持 Compiz 0.8.18（Debian 12/13）；Ubuntu 24.04 / Mint 22 的 Compiz 0.9 会被脚本拒绝。

## 上游资产（安装时下载，SHA256 校验）

| 组件 | URL | 版本 | 许可 | SHA256 |
|---|---|---|---|---|
| EasySur | `https://github.com/amonisachicken/easysur-gtk-theme/releases/download/v1.2.1/EasySur-v1.2.1-themes.tar.xz` | v1.2.1 | MIT | `98e1acb50d3a29809ef7735e3b5f9c588742f0db0b9a8b31a50105700d86e5f2` |
| WhiteSur 图标 | `https://codeload.github.com/vinceliuice/WhiteSur-icon-theme/tar.gz/refs/tags/2026-09-10` | 2026-09-10 | GPL-3.0 | `406c9cd59705583f1754b0eaca96cc48bafda042b88ef143f16d8ae1820ecd95` |
| Podium X11 | `https://github.com/amonisachicken/podium-x11/releases/download/v0.1.3/podium-x11-x86_64-linux.tar.gz` | v0.1.3 | Apache-2.0 | `cfca05906dbb728862bbb88200f2c3d37cf90d478b6af668e7940fd1e922413f` |
| Plank Reloaded | `https://github.com/zquestz/plank-reloaded/releases/download/0.11.179/plank-reloaded-debian_0.11.179-1_amd64.deb` | 0.11.179 | GPL-3.0 | `6437ab65531292e0c266f09c868a04852af6c5156f3e4428f47ea62a5f6e577e`（Debian）/ `3285be2358053d0d7d7dcca5ca005588ad1dea6ea1cfb6b0b28bcb934a10fc8c`（Ubuntu） |

缓存目录：`/var/cache/legacy-fruit-shell`（可用 `LEGACY_FRUIT_CACHE` 覆盖）、
Podium 在 `~/.cache/legacy-fruit-shell/`；Plank Reloaded 的 `.deb` 在 `~/.cache/legacy-fruit-shell/plank-reloaded/`。

## 明确排除

- Apple 的 macOS / Mojave 壁纸（版权归 Apple）；
- Microsoft Windows 字体（只在授权设备上使用），本项目用 Inter / Noto Sans CJK；
- SF Pro（不可再分发）；
- `x64Bits/plank-themes`（上游无许可证）；
- 预编译第三方二进制（Podium 与 Plank Reloaded 运行时从各自官方 release 下载并校验 SHA256）。

## 许可文件

- `LICENSE`：MIT（脚本、配置、原创 Plank 主题、壁纸、面板小程序）
- `LICENSES/GPL-3.0.txt`：GPL-3.0 全文
- `LICENSES/GPL-2.0-or-later.txt`：GPL-2.0-or-later 全文（Compiz 装饰器中的 fvwm2 代码、maximizezoom 插件）
- `LICENSES/LGPL-2.0-or-later.txt`：LGPL-2.0-or-later 全文（Compiz gtk-window-decorator）
- `configs/icons/NOTICE.md`：图标衍生出处
- `THIRD_PARTY_LICENSES.md`：上游组件许可汇总
