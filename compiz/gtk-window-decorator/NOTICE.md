# 版权与许可说明

`gtk-window-decorator.c` 来自 Compiz 0.8.18 的 `gtk-window-decorator`：

- Copyright © 2006 Novell, Inc.
- 根据 Debian `compiz` 源码包的版权信息，文件另有 Matthias Clasen 的版权；
- 其中的 `convert_property` / `handle_selection_request` 等实现来自 fvwm2，适用 GPL-2.0-or-later；
- 其余部分适用 LGPL-2.0-or-later。

许可全文见仓库根目录 `LICENSES/LGPL-2.0-or-later.txt` 和 `LICENSES/GPL-2.0-or-later.txt`。
完整的上游 Debian 版权与许可声明可从 Debian 的 `compiz` 源码包 `/usr/share/doc/compiz*/copyright` 查阅。

本项目在上游源码基础上加入了标题栏输入、按钮事件窗口与 Compiz 外框尺寸对齐等修补；
修补后的完整文件随仓库提供，安装时由 `scripts/install-compiz.sh` 在目标机器上编译。
