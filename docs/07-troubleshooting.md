# 常见问题

| 现象 | 处理 |
|---|---|
| 面板没变成 Fruit 布局 | `gsettings get org.mate.panel default-layout` 应为 `'fruit'`；运行 `./scripts/apply-mate.sh` 或注销重登 |
| 主题切换小程序不见 | `pgrep -a fruit-theme-toggle-applet`；手动运行看报错；确认 `/usr/share/dbus-1/services/org.mate.panel.applet.FruitThemeToggleAppletFactory.service` 存在 |
| 全局菜单不出现 | `pgrep -a appmenu-registr`；`gsettings get org.mate.interface gtk-shell-shows-app-menu`；确认 `~/.config/gtk-3.0/settings.ini` 有 `gtk-modules=appmenu-gtk-module`；装 `mate-applet-appmenu appmenu-gtk3-module appmenu-registrar`；重启应用 |
| 全局菜单空白 | 需要重新启动 GTK 应用；GTK2 应用不走全局菜单 |
| 窗口按钮不在左边 | `gsettings get org.mate.Marco.general button-layout` 应为 `'close,minimize,maximize:'` |
| 窗口看着是旧主题 | Marco 主题名要与 GTK 主题同名；`gsettings get org.mate.Marco.general theme` 应为 EasySur-* |
| 主题切换没反应 | `./scripts/theme-ctl.sh status`；`apply-mate.sh --no-restart` 是否需要 sudo？脚本拒绝 root，需以桌面用户运行 |
| Dock 不出现 | `pgrep -x plank`；确认 `dpkg -l plank-reloaded`；看 `~/.cache/legacy-fruit-plank.log` |
| 启动台不出 | `pgrep -a podium-x11`；`~/.cache/legacy-fruit-podium.log`；仅 x86_64 |
| 启动台背景壁纸不对 | Podium 需 ≥0.1.3；`podium-x11 doctor` 的 `wallpaper:` 行应指向 MATE `org.mate.background picture-filename` 对应的图片 |
| Podium 触摸板横向不翻页 | 确认 `org.mate.peripherals-touchpad horizontal-two-finger-scrolling` 和 `horizontal-edge-scrolling` 为 `true`；重新运行 `./scripts/apply-mate.sh` |
| 顶部面板仍是白字/深底 | 确认已运行新版 `install-themes.sh`（主题 CSS 有 `legacy-fruit-shell MATE panel foreground` 覆盖块），且 gtk-theme 为 EasySur-* |
| Caja 前进/后退仍显示文字标签 | 确认 `~/.config/gtk-3.0/gtk.css` 含 `legacy-fruit-shell caja toolbar labels` 段；重启 Caja 或重新登录。不要用 `org.mate.interface toolbar-style=icons`，那会影响全部工具栏 |
| Caja 前进/后退旁仍有历史下拉箭头 | 确认 `~/.config/gtk-3.0/gtk.css` 含 `legacy-fruit-shell caja history arrows` 段；GTK 不会运行中重载 CSS，重启 Caja 或重新登录 |
| 触摸板自然滚动没开 | `gsettings get org.mate.peripherals-touchpad natural-scroll` 应为 `true`；运行 `./scripts/apply-mate.sh`；必要时注销重登 |
| 输入法/托盘图标过大 | 确认已运行新版 `install-themes.sh`（主题 CSS 含 `-NaTrayApplet-icon-size: 16px`），然后重启面板或注销重登 |
| Chromium 新 profile 顶部仍有系统标题栏 / 外观不是 GTK | 确认 `/etc/chromium/master_preferences` 的 `browser.custom_chrome_frame` 为 `true`、`extensions.theme.system_theme` 为 `1`，并用全新 profile 首次启动（不要加 `--no-first-run`）；已有 profile 到“外观”里手动关闭“使用系统标题栏和边框”、主题选“使用 GTK” |
| Chromium 从 Dock 启动仍闪退 | 检查 `~/.config/plank/dock1/launchers/chromium.dockitem` 的 `Launcher` 应指向 `/usr/local/share/applications/chromium.desktop`；旧的 `/usr/share/applications/chromium.desktop` 会走 `/usr/bin/chromium`。重新运行 `./scripts/install-dock.sh` |
| 中文显示为方块 | 装 `fonts-noto-cjk` 后注销重登 |
| 输入法不出候选 | 确认 `/etc/environment` 和 `org.mate.interface gtk-im-module` 都是 fcitx；注销重登 |
| 面板布局怎么恢复默认 | `gsettings set org.mate.panel default-layout 'default'; mate-panel --reset` 后启动面板 |
| 想只恢复面板 | `dconf reset -f /org/mate/panel/` 再注销重登 |
| 启用 Compiz 后仍启动 Marco | `gsettings get org.mate.session.required-components windowmanager` 应为 `'compiz'`；确认 `compiz --version` 是 0.8.18；注销重登（改设置不会即时换窗口管理器） |
| Compiz 最大化没有 Zoom | 确认用 `--compiz` 安装过且 `/usr/lib/compiz/libmaximizezoom.so` 存在；当前 profile 应为 `Default`，`[core]` 插件列表含 `maximizezoom`；重新运行 `sudo ./scripts/install-compiz.sh` 后注销重登 |
| Compiz 下“关于”等小对话框关闭按钮 / 最大化窗口按钮点击区偏移 | 使用仓库中修补后的 gwd（`compiz/gtk-window-decorator`）；运行 `sudo ./scripts/install-compiz.sh`，然后注销重登。只重启 Compiz 不会换掉正在运行的 gwd |
| Compiz 菜单淡入淡出 | 使用仓库 `configs/compiz/compizconfig/Default.ini`；Animation 的菜单 Open/Close 行应为 `animation:None`，重新运行 `./scripts/apply-compiz.sh` 后注销重登 |
| Compiz 起不来或版本不对 | 本层只支持 Compiz 0.8.18；Ubuntu 24.04 / Mint 22 的 Compiz 0.9 会被 `install-compiz.sh` 拒绝。切回 Marco：`gsettings set org.mate.session.required-components windowmanager marco` |
| 关闭“关于”等对话框后 Compiz 退出 / 回退到 Marco | 保留 profile 的 `s0_close_matches`，其中应排除 `Dialog` / `ModalDialog`；重新运行 `./scripts/apply-compiz.sh` 并注销重登。Compiz 0.8.18 对对话框做关闭 Zoom 动画在部分环境会崩溃 |
