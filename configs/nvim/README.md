# Neovim 配置

来自源项目 `macbook-revived-project/configs/nvim`（2026-12-07，Neovim 0.12.7）：

- `init.lua`：lazy.nvim 引导 + lualine/nvim-tree/indent-blankline 配置
- `lua/plugins/init.lua`：插件清单（7 个）
- `lazy-lock.json`：插件 commit 锁定
- `cache/nvim-lazy/lazy.tar.zst`：插件树（7.1 MB，含 `.git`）

目标机是 Debian 13 的 Neovim **0.10.4**；实测缓存可直接加载，`PLUGINS=7`，
`checkhealth` 无致命错误。安装脚本会验证插件数 7；若以后不兼容，按计划重建离线缓存。
