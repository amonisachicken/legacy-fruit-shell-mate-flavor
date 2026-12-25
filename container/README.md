# Debian 13 + MATE 测试容器

用 podman 在无头环境里复现「Debian 13 + MATE 1.26/1.27」桌面，用来开发和验证
Legacy Fruit Shell（MATE flavor）。画面可以用 xrdp 看，也可以直接截图。

| 文件 | 作用 |
|---|---|
| `Containerfile` | 构建镜像 `localhost/debian-mate-fruit:latest`（含 MATE、fcitx5、全局菜单、构建工具） |
| `build.sh` | `podman build --network=host ...` |
| `up.sh` | 重建容器、把仓库放进 `/home/pantheon/...`、启动 Xvfb + MATE 会话 |
| `start-session.sh` | 容器内：起 Xvfb `:99` 并以 pantheon 运行 `mate-session` |
| `test-install.sh` | 宿主：以 pantheon 在容器内执行 `scripts/install.sh`（参数透传） |
| `shot.sh` | 宿主：从容器抓整屏 PNG |
| `shot.py` | 容器内：`python3-gi` 抓根窗口（无需显示器客户端） |
| `startwm.sh` | xrdp 登录时启动 `mate-session`（RDP 方式） |
| `restore-locales.sh` | 给 slim 镜像补回 `/usr/share/locale`（中文界面） |

## 快速开始

```bash
cd container
./build.sh
./up.sh
./test-install.sh --no-apps     # 第一次建议 --no-apps（镜像里已装好依赖）
./shot.sh /tmp/mate-desktop.png
```

`up.sh` 可选环境变量：

```bash
# 离线/加速测试：用本机已有缓存，避免在容器里慢速下载
EASYSUR_TAR=/path/EasySur-v1.2.1-themes.tar.xz \
WHITESUR_TAR=/path/WhiteSur-icon-theme-2026-09-10.tar.gz \
PODIUM_TAR=/path/podium-x11-x86_64-linux.tar.gz \
PLANK_RELOADED_DEB=/path/plank-reloaded-debian_0.11.179-1_amd64.deb \
./up.sh
```

缓存目标路径：

- `/var/cache/legacy-fruit-shell/EasySur-v1.2.1-themes.tar.xz`
- `/var/cache/legacy-fruit-shell/WhiteSur-icon-theme-2026-09-10.tar.gz`
- `/home/pantheon/.cache/legacy-fruit-shell/podium-x11-x86_64-linux.tar.gz`
- `/home/pantheon/.cache/legacy-fruit-shell/plank-reloaded/plank-reloaded-debian_0.11.179-1_amd64.deb`

## RDP 查看

`up.sh` 把容器的 3389 映射到 `127.0.0.1:13393`：

```bash
xfreerdp3 /v:127.0.0.1:13393 /u:pantheon /p:mate /cert:ignore
```

（`startwm.sh` 直接 `dbus-run-session -- mate-session`；容器里没有 systemd，由
`entrypoint.sh` 手动起 xrdp-sesman / xrdp。）

## Compiz 可选层

Compiz 层默认不安装。要在这个容器里验证：

```bash
# 1. 安装 Compiz 依赖、自定义 gwd 和 maximizezoom（容器内 root）
podman exec debian-mate bash -lc \
  'cd /home/pantheon/legacy-fruit-shell-mate-flavor && ./scripts/install-compiz.sh'

# 2. 写入 profile 并切换 MATE windowmanager（容器内 pantheon，需要会话环境）
BUS=$(podman exec debian-mate cat /tmp/pantheon-bus)
podman exec debian-mate bash -lc "su - pantheon -c \"export DISPLAY=:99 XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS='$BUS' XDG_CURRENT_DESKTOP=MATE XDG_SESSION_TYPE=x11; cd ~/legacy-fruit-shell-mate-flavor && ./scripts/apply-compiz.sh\""

# 3. 重启会话；start-session.sh 会同时清理旧的 Compiz / gwd
podman exec debian-mate bash /home/pantheon/legacy-fruit-shell-mate-flavor/container/start-session.sh
```

验证：`pgrep -a compiz` 应为 `compiz ccp`，`readlink /proc/$(pgrep -u pantheon -x gtk-window-deco)/exe` 应为 `/usr/local/bin/gtk-window-decorator`，`grep maximizezoom /proc/$(pgrep -u pantheon -x compiz)/maps` 应能匹配到插件。切回 Marco 用 `gsettings set org.mate.session.required-components windowmanager marco` 后再重启会话。

## 测试注意

- 容器内 `pantheon` 有 NOPASSWD sudo，方便安装器跑 apt / 写系统目录；这只是测试镜像的行为；
- 图形会话用 `XDG_RUNTIME_DIR=/run/user/1000`、`DISPLAY=:99`，会话总线地址存在
  `/tmp/pantheon-bus`（`start-session.sh` 写）；
- 截图用 `python3 /tmp/shot.py out.png`，需要 `python3-gi`、`gir1.2-gtk-3.0`；
- `xdotool` 可用来模拟点击（例：点主题切换小程序、打开菜单）；
- 面板布局/小程序调试：
  ```bash
  dconf dump /org/mate/panel/
  gsettings get org.mate.panel object-id-list
  ps -u pantheon -o comm= | grep -E 'fruit-theme|clock-applet|appmenu'
  ```
