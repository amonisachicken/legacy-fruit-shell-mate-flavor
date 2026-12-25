# 第三方组件与许可

本项目自己的代码、配置、原创 Plank 主题、壁纸和面板小程序采用 MIT（见 `LICENSE`）。
以下组件由安装器从上游获取或由 apt 安装，遵循各自许可。

| 组件 | 许可 | 获取方式 | 备注 |
|---|---|---|---|
| EasySur GTK + Metacity | MIT | GitHub release v1.2.1 | GTK / Marco(metacity) 主题 |
| WhiteSur-icon-theme | GPL-3.0 | GitHub tag `2026-09-10` | 图标主题 |
| `fruit-caja` / `org.mate.control-center` / `fruit-start*` 图标 | GPL-3.0 | 本项目衍生自 WhiteSur | 完整 GPL 文本见 `LICENSES/GPL-3.0.txt` |
| Podium X11 | Apache-2.0 | GitHub release（可选） | 仅 x86_64，用户安装 |
| Plank Reloaded | GPL-3.0 | GitHub release 0.11.179 | Dock，官方预编译 `.deb`，不编译 |
| MATE 桌面 / mate-applet-appmenu / appmenu-gtk3-module / appmenu-registrar | GPL/LGPL | apt | 桌面、全局菜单 |
| Compiz 0.8.18（可选层） | GPL-2.0/LGPL-2.0 等 | apt | 仅 `--compiz` 启用；不安装 Fusion Icon / Emerald |
| `compiz/gtk-window-decorator`（本项目修补版） | LGPL-2.0-or-later；部分 fvwm2 代码 GPL-2.0-or-later | 仓库自带源码，安装时编译 | 可选 Compiz 层的窗口装饰器 |
| `maximizezoom` Compiz 插件 | GPL-2.0-or-later | 仓库自带源码，安装时编译 | 可选 Compiz 层的最大化 Zoom 动画 |
| fcitx5 | GPL/LGPL | apt | 输入法 |
| Inter | SIL OFL 1.1 | apt | UI 字体 |
| Noto Sans CJK | SIL OFL 1.1 | apt | 中文字体 |
| Cascadia Code | SIL OFL 1.1 | apt（可选） | 终端字体 |

## 明确排除的非自由内容

- **Apple 的 Mojave / macOS 壁纸**：版权归 Apple，不进入仓库、不由安装器下载；
- **Microsoft Windows 字体**（微软雅黑等）：只允许在授权设备上使用，不再分发；
- **SF Pro**：不可再分发；本项目用 Inter 近似；
- **`x64Bits/plank-themes`**：上游仓库没有许可证，不能随发行版分发；本项目使用自己编写的 `Fruit-Light` / `Fruit-Dark`；
- 本项目不内置第三方二进制；Podium 与 Plank Reloaded 由安装器从各自官方 release 下载并校验 SHA256；
- Compiz 可选层包含两份第三方**源码**（`compiz/gtk-window-decorator` 与 `compiz/maximizezoom`），由安装器在目标机器上编译，不分发预编译二进制。

## 上游链接

- EasySur: https://github.com/amonisachicken/easysur-gtk-theme (MIT)
- WhiteSur: https://github.com/vinceliuice/WhiteSur-icon-theme (GPL-3.0)
- Podium: https://github.com/amonisachicken/podium-x11 (Apache-2.0)
- Plank Reloaded: https://github.com/zquestz/plank-reloaded (GPL-3.0)
- mate-applet-appmenu / vala-panel-appmenu: https://github.com/rilian-la-te/vala-panel-appmenu (GPL/LGPL)
- Compiz (gtk-window-decorator 源码来源): https://gitlab.com/compiz/compiz-core (LGPL-2.0-or-later / GPL-2.0-or-later)
- Compiz 0.8.18 的 Debian 源码与许可信息: https://tracker.debian.org/pkg/compiz
