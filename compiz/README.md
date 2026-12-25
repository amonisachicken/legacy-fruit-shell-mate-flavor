# Compiz 可选层源码

本目录是 Legacy Fruit Shell（MATE flavor）的 **可选 Compiz 层**所用源码，默认不安装、不启用；只由 `scripts/install-compiz.sh` 构建并安装。

| 路径 | 内容 | 许可 |
|---|---|---|
| `gtk-window-decorator/gtk-window-decorator.c` | Compiz 0.8.18 的 `gtk-window-decorator`，已合入本项目的标题栏输入修复 | LGPL-2.0-or-later；部分 fvwm2 代码为 GPL-2.0-or-later |
| `maximizezoom/` | 独立的 Compiz 0.8 最大化/还原纯 Zoom 插件源码和元数据 | GPL-2.0-or-later |

许可全文见仓库根目录 `LICENSES/`；来源与第三方说明见 `THIRD_PARTY_LICENSES.md`。

## gtk-window-decorator 的本地改动

源文件基于 Compiz 0.8.18，并合入了以下修复：

- 标题栏空白点击区域、tap-to-drag 和双击最大化：按下时不立即移动窗口，只有拖动超过 `DOUBLE_CLICK_DISTANCE` 才启动移动；
- 非最大化窗口的左侧窗口按钮与可见交通灯对齐，避免点击区偏下；
- Grid 侧半屏（仅垂直最大化）时保留正常标题栏偏移，避免事件窗口被顶面板遮住；
- 修正标题栏按钮事件窗口：按 Compiz 实际下发的 `_NET_FRAME_EXTENTS` 与 Marco 主题几何的差值补偿，并监听该属性变化。这样既修复不可缩放“关于”类对话框的关闭按钮，又不会把最大化窗口的点击区推偏；
- 保留 Compiz 0.8 / Marco 1.22+ 下的按钮位置、标题栏事件窗和屏幕边缘事件窗修复。

该文件只用于 Compiz 0.8.18（Debian 12、13 的 Compiz 版本）。Ubuntu/Mint 当前提供的 Compiz 0.9 使用不同插件 ABI 和装饰器源码，启用脚本会明确拒绝，而不是安装半可用状态。

## 构建

安装脚本使用系统 Compiz 0.8.18 头文件和库直接编译；依赖清单见 `scripts/install-compiz.sh`。构建步骤不复制预编译二进制，也不修改系统自带的 `/usr/bin/gtk-window-decorator`。
