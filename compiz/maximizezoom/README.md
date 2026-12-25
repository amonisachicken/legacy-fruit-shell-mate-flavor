# maximizezoom

独立的 Compiz 0.8 插件：在窗口进入或退出完整最大化时，用纯缩放动画（ease-out cubic）过渡装饰后矩形；不依赖 Animation 插件的最大化效果，也不改变窗口几何、焦点或 Grid 半屏逻辑。

- 源码许可：GPL-2.0-or-later（见 `LICENSES/GPL-2.0-or-later.txt`）；
- 元数据：`maximizezoom.xml`；
- 默认时长 280 ms，可在 CCSM 中调整；
- 调试时可设置 `MAXIMIZEZOOM_DEBUG=1`，日志写到 `/tmp/maximizezoom.log`。
