# Dock

## Plank Reloaded

- 包：`plank-reloaded` **官方预编译 `.deb`**（版本 0.11.179，x86_64），不编译源码；
- Debian 与 Ubuntu/Mint 用不同包；安装脚本 `scripts/install-plank-reloaded.sh` 下载并校验 SHA256；
- 安装时会移除旧的系统 `plank` / `libplank1` / `libplank-common`，避免包冲突；
- 主题：`configs/plank/themes/Fruit-{Light,Dark}`（本项目原创，MIT）安装到
  `~/.local/share/plank/themes/`；
- 位置：底部居中；图标 48 px；**关闭悬停放大**（`zoom-enabled false`）；
- 固定项：Caja、Podium（可选）、Chromium（如已安装，走 wrapper 桌面文件）、
  Firefox / Thunderbird（如已安装）、MATE 终端、系统监视器、MATE 控制中心、回收站；
- 启动：`~/.config/autostart/plank.desktop`（`OnlyShowIn=MATE;`）。

Plank Reloaded 与发行版 `plank` 冲突，但用户配置、dockitem 和主题路径保持兼容。

## 运行指示器：不编译、不打补丁

`Fruit-*.dock.theme` 里：

- `IndicatorStyle=2`（实心圆点，而不是默认的径向光斑）；
- `IndicatorSize=1`、`IndicatorColor` 浅/深两套；
- `ActiveItemStyle=3` + `ActiveItemColor=0;;0;;0;;0`（关掉 active 光斑）。

这些只是 `dock.theme` 参数，不需要给 Plank Reloaded 打补丁或编译。

## Podium（可选启动台）

- 来源：https://github.com/amonisachicken/podium-x11 ，v0.1.3（Apache-2.0），仅 x86_64；
- 用户级安装到 `~/.local/bin/podium-x11`、`~/.local/share/applications/`、`~/.local/share/icons/hicolor/`；
- 自启动：`podium-x11 service`；`Super+Space` 呼出（程序自己 XGrabKey）；
- 壁纸：v0.1.3 起读取 MATE 的 `org.mate.background` `picture-filename`，并按
  `XDG_CURRENT_DESKTOP` 优先当前桌面，避免在 MATE 会话中读到 GNOME 的发行版默认值；
- 安装时从官方 release 下载并校验 SHA256；失败只警告、不影响 Dock。

## Plank 设置

```bash
S=net.launchpad.plank.dock.settings:/net/launchpad/plank/docks/dock1/
gsettings list-recursively "$S"
```

安装器写入：`theme`、`position bottom`、`alignment center`、`icon-size 48`、
`zoom-enabled false`、`hide-mode none`、`dock-items` 等。

## 已知现象

| 现象 | 处理 |
|---|---|
| Dock 不显示 | `pgrep -x plank`、看 `~/.cache/legacy-fruit-plank.log`；确认 `plank-reloaded` 已装 |
| 悬停放大 | `gsettings set net.launchpad.plank.dock.settings:/net/launchpad/plank/docks/dock1/ zoom-enabled false` 后重启 plank |
| 主题切换后 Dock 不换色 | 等 1–2 秒；`apply-mate.sh` 发现主题变化会重启 Plank |
| 托盘图标缺失 | `org.mate.panel enable-sni-support true` |
| Dock 上方一条半透明横带（个别驱动） | 换 Marco 合成器或关闭 Dock 阴影相关设置；本项目未复现 |
