# 主题、图标、字体、壁纸

## 窗口 / GTK 主题

| 位置 | 内容 |
|---|---|
| `/usr/share/themes/EasySur-Light` | GTK 2/3/4、Metacity 1/3、Cinnamon、GNOME Shell、xfwm4、Plank |
| `/usr/share/themes/EasySur-Dark` | 同上深色 |
| 上游 | https://github.com/amonisachicken/easysur-gtk-theme ，v1.2.1（MIT） |

- GTK 主题：`org.mate.interface gtk-theme`
- 窗口管理器主题：`org.mate.Marco.general theme`
- 两个键要用同一个名字（EasySur-Light / EasySur-Dark）；
- 标题栏是 EasySur 的纵向灰色渐变 + 左侧红黄绿按钮；Marco 读 metacity-1 目录。

## 图标

- `/usr/share/icons/WhiteSur-light`、`WhiteSur-dark`、`WhiteSur`（GPL-3.0，上游 vinceliuice/WhiteSur-icon-theme，tag `2026-09-10`）
- 本项目在用户目录覆盖：
  - `caja.desktop` → 图标 `fruit-caja`（WhiteSur 衍生，GPL-3.0）
  - `mate-control-center.desktop` → 图标 `org.mate.control-center`（替换滑杆为齿轮）
  - `fruit-start.svg`：白色 Apple 菜单图标（`configs/icons/fruit-start.svg`，衍生自 WhiteSur `start-here`，GPL-3.0），供面板菜单使用
- 图标缓存：`gtk-update-icon-cache -f -t ~/.local/share/icons/hicolor`

## 字体

- `fonts-inter` → 界面 `Inter 10`
- `fonts-noto-cjk` → 中文
- `fonts-cascadia-code`（可选）→ 终端等宽字体；没有则退回 Monospace
- 渲染：`org.mate.font-rendering` dpi 96 / `rgba` 抗锯齿 / `slight` hinting / `rgb` 顺序

## 壁纸

**完全由 MATE 桌面设置决定**：`org.mate.background picture-filename`。
安装器只把 6 张自由壁纸放到 `/usr/share/backgrounds/legacy-fruit-shell`，不修改 `picture-filename`。

项目壁纸（MIT，Blender 渲染）：`legacy-{day,night}.jpg`、`legacy-{rose,olive}-{day,night}.jpg`。

主题切换**完全不碰壁纸**：浅色 ↔ 深色只改 EasySur / WhiteSur / Plank 主题。

## 手动切换

```bash
./scripts/theme-ctl.sh toggle        # 左键等价
./scripts/theme-ctl.sh status        # mode=light|dark
gsettings set org.mate.interface gtk-theme 'EasySur-Dark'
gsettings set org.mate.Marco.general theme 'EasySur-Dark'
```
