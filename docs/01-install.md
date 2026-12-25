# 安装

## 一条命令

在带 MATE 桌面的 Debian / Ubuntu / Mint 上，以普通用户运行：

```bash
curl -fsSL https://amonisachicken.github.io/legacy-fruit-shell-mate-flavor/install.sh | sh
```

## 支持范围

- Debian 12+（trixie / Ubuntu 24.04+ / Linux Mint 22+）
- MATE 1.26 及以上（marco 1.26、mate-panel 1.26/1.27）
- X11 会话（MATE 默认；Wayland 未测试）
- x86_64；Podium 预编译包仅 x86_64，其它架构自动跳过启动台
- 可选 Compiz 层另有更窄范围：仅 Compiz 0.8.18（Debian 12/13），不支持 Ubuntu 24.04 / Mint 22 的 Compiz 0.9

安装器开头会检查：

- 不是 root；
- `/etc/os-release` 是 Debian 系；
- 存在 `mate-panel`（MATE 桌面）；
- 有 `sudo`、`curl`、`tar`。

## 可选参数

```bash
# 深色主题
curl -fsSL https://.../install.sh | sh -s -- --dark

# 不装 Dock / 不装输入法 / 不自动应用
curl -fsSL https://.../install.sh | sh -s -- --no-dock --no-fcitx --no-apply

# 只下载/检查，不改系统
curl -fsSL https://.../install.sh | sh -s -- --dry-run

# 可选 Compiz 层（仅 Debian 12/13 的 Compiz 0.8.18）
curl -fsSL https://.../install.sh | sh -s -- --compiz

# 强制/跳过 Apple 键盘映射（keyd + xbindkeys；默认按 Apple 键盘自动判断）
curl -fsSL https://.../install.sh | sh -s -- --keyboard
curl -fsSL https://.../install.sh | sh -s -- --no-keyboard

# 保留现有登录 shell，不装 zsh 配置
curl -fsSL https://.../install.sh | sh -s -- --no-zsh

# 跳过可选项目（示例）
curl -fsSL https://.../install.sh | sh -s -- --no-nvim --no-maple --no-power --no-dns-lock
```

支持：`--light`、`--dark`、`--no-apps`、`--no-themes`、`--no-wallpapers`、
`--no-panel-plugin`、`--no-dock`、`--no-fcitx`、`--no-apply`、`--compiz`、
`--keyboard`、`--no-keyboard`、`--no-zsh`、`--no-nvim`、`--no-terminal-wrapper`、
`--terminal-desktop`、`--no-browser-policies`、`--no-maple`、`--maple-source`、
`--no-power`、`--no-dns-lock`、`--dry-run`。

## 安装器做了什么

1. 下载本仓库 tar 包到 `~/.local/share/legacy-fruit-shell-mate-flavor`（先清空再解包，天然幂等）；
2. `install-apps.sh`（sudo）：apt 安装 MATE 组件、`mate-tweak`、fcitx5、appmenu 相关包、编译依赖；若指定 `--compiz`，紧接着由 `install-compiz.sh` 安装 Compiz 0.8.18、编译自定义装饰器与插件；
3. `install-themes.sh`（sudo）：下载 EasySur v1.2.1（GTK + Metacity/Marco，MIT）与 WhiteSur 图标（GPL-3.0），安装到 `/usr/share/themes`、`/usr/share/icons`，并给 EasySur 主题追加 MATE 面板前景色 CSS（Light 黑字 / Dark 白字）；
4. `install-wallpapers.sh`（sudo）：安装 6 张自由壁纸到 `/usr/share/backgrounds/legacy-fruit-shell`（**不设默认**）；
5. `install-panel-applet.sh`：编译主题切换小程序（C）+ 安装 `.mate-panel-applet`、D-Bus service、面板布局 `fruit.layout`、电源菜单 `fruit-power.desktop`；
6. `install-chromium-wrapper.sh`（sudo，若已安装 Chromium）：安装 `/usr/local/bin/chromium` wrapper 与 Chromium `.desktop` 覆盖，避免 `appmenu-gtk-module` 重复加载导致段错误；并在 `/etc/chromium/master_preferences` 设置新 profile 默认关闭“使用系统标题栏和边框”、外观使用 GTK；
7. `install-dock.sh`（用户级）：从官方 release 安装 Plank Reloaded（官方 `.deb`）、Fruit Plank 主题、Caja/设置中心图标覆盖、回收站启动器、可选 Podium X11；若已安装 Chromium，Dock 固定项指向 wrapper 桌面文件；
8. `install-fcitx5.sh`：fcitx5 配置、环境变量、自启动；
8.5. `install-keyboard.sh`（检测到 Apple 键盘或 `--keyboard` 时）：安装 keyd/xbindkeys/rofi，写入 `/etc/keyd/default.conf`（F9–F11 音量、左 Command→Ctrl、CapsLock→组合键）、`~/.xbindkeysrc`（F3 窗口切换、F4 Podium、组合键切 fcitx5）与 `~/.config/autostart/xbindkeys.desktop`；
8.6. `install-zsh.sh`（`--no-zsh` 可跳过）：安装 zsh + zsh-autosuggestions + zsh-syntax-highlighting，备份并注入 `~/.zshrc`（保留已有 nvm 块，zshrc 自身也带 nvm 加载），把登录默认 shell 切到 `/usr/bin/zsh`；
8.7. `install-nvim.sh`（`--no-nvim` 可跳过）：注入 `configs/nvim/` 到 `~/.config/nvim`，解出离线 Lazy 插件树（SHA256 校验）；
8.8. `install-terminal-wrapper.sh`（`--no-terminal-wrapper` 可跳过）：安装 `/usr/local/bin/macbook-terminal-run`，`--terminal-desktop` 时才覆盖 `Terminal=true` 条目；
8.9. `install-browser-policies.sh`（`--no-browser-policies` 可跳过）：写入 Chromium/Chrome/Firefox 策略；
8.10. `install-maple-font.sh`（`--no-maple` 可跳过）：安装 Maple Mono NF CN（优先 `--source`/本地 `cache/fonts/maple-mono`，否则 GitHub v7.9 release）；
8.11. `install-power.sh`（`--no-power` 可跳过）：安装 TLP（+ Apple 机器的 mbpfan）并写入默认配置；
8.12. `lock-dns.sh`（`--no-dns-lock` 可跳过）：DNS 锁定到 180.76.76.76 + 8.8.8.8；
9. `apply-mate.sh`：通过 gsettings/dconf 写入 GTK、Marco、面板、快捷键、触摸板自然滚动/水平滚动/轻点、mate-terminal 默认 profile（字体/配色/尺寸）等设置；在用户 `gtk.css` 追加 Caja 前进/后退按钮隐藏文字标签和移除历史下拉箭头的规则；
10. 仅在 `--compiz` 时：在 `apply-mate.sh` 之后由 `apply-compiz.sh` 写入 Compiz profile 并把 MATE 的 `windowmanager` 切到 `compiz`。详见 [10-compiz.md](10-compiz.md)。

需要输入一次 sudo 密码；安装完成后注销并重新登录一次最稳妥。启用 Compiz 时同样需要注销重登。

## 手动安装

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
sudo ./scripts/install-chromium-wrapper.sh   # 已安装 Chromium 时，需在 Dock 之前
./scripts/install-dock.sh
./scripts/install-fcitx5.sh
./scripts/apply-mate.sh --mode light

# 可选 Compiz 层（必须在基础层安装后）
sudo ./scripts/install-compiz.sh
./scripts/apply-compiz.sh
```

## 安装后

- 面板应为 28 px 顶栏：苹果菜单 · 全局菜单 · （通知区）· 时钟 · 主题切换 · 电源；浅色模式浅底黑字，深色模式深底白字；
- 桌面默认隐藏主文件夹、计算机、网络、回收站、挂载卷等系统图标（MATE Tweak 可调整）；
- 主题切换部件：左键切换 EasySur 浅/深色，右键打开外观设置；
- Dock 为 Plank Reloaded，底部居中，48 px；
- `Super+Space` 呼出 Podium（如果安装了）；触摸板横向滚动可翻页；
- 输入法 `Ctrl+Space` 切换，`fcitx5-remote -n` 应为 `pinyin`；
- 输入法/托盘图标依赖 `org.mate.panel enable-sni-support true`（`apply-mate.sh` 已设置），
  X11 下通知区会显示在时钟左侧；GTK3 应用的菜单显示在顶栏（`~/.config/gtk-3.0/settings.ini`）。
- 如果启用了 Compiz：注销重登后窗口管理器应为 Compiz，`gsettings get org.mate.session.required-components windowmanager` 返回 `'compiz'`；退出/切换见 [10-compiz.md](10-compiz.md)。

## 卸载

```bash
sudo apt remove plank-reloaded fcitx5 fcitx5-chinese-addons
sudo rm -rf /usr/share/themes/EasySur-* \
            /usr/share/icons/WhiteSur* \
            /usr/share/backgrounds/legacy-fruit-shell \
            /usr/libexec/mate-panel/fruit-theme-toggle-applet \
            /usr/share/mate-panel/applets/fruit-theme-toggle.mate-panel-applet \
            /usr/share/mate-panel/layouts/fruit.layout \
            /usr/share/applications/fruit-power.desktop \
            /usr/share/dbus-1/services/org.mate.panel.applet.FruitThemeToggleAppletFactory.service
sudo apt remove appmenu-gtk3-module appmenu-registrar mate-applet-appmenu
rm -rf ~/.local/share/legacy-fruit-shell-mate-flavor \
       ~/.local/share/plank/themes/Fruit-* \
       ~/.local/share/applications/{caja,mate-control-center,fruit-trash,fruit-power}.desktop \
       ~/.local/share/icons/hicolor/*/apps/{fruit-caja.png,org.mate.control-center.svg} \
       ~/.config/plank ~/.config/fcitx5 ~/.config/fruit-shell \
       ~/.config/autostart/{plank,appmenu-registrar,org.fcitx.Fcitx5,dev.podium.PodiumX11}.desktop
# 从 ~/.config/gtk-3.0/settings.ini 的 gtk-modules 行去掉 appmenu-gtk-module
```

如果启用过 Compiz 可选层，先切回 Marco 并注销重登：

```bash
gsettings set org.mate.session.required-components windowmanager marco
```

然后移除可选层：

```bash
sudo rm -f /usr/local/bin/gtk-window-decorator \
           /usr/lib/compiz/libmaximizezoom.so \
           /usr/share/compiz/maximizezoom.xml
rm -rf ~/.config/compiz
sudo apt remove compiz compiz-mate compizconfig-settings-manager \
                compiz-plugins compiz-plugins-main compiz-plugins-extra
```

最后在“外观”里恢复原来的主题/图标/面板布局，或 `dconf reset -f /org/mate/panel/`（注销重登）。

## 非自由内容

仓库和安装器不包含：Apple 壁纸、Windows 字体、SF Pro、无许可第三方主题、预编译第三方二进制（Podium 由安装时从官方 release 下载并校验 SHA256）。
