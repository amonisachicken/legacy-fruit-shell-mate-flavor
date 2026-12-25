-- 1. 引导安装 lazy.nvim（必须在最开头）
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath) -- 关键：必须在 require("lazy") 前执行

-- 2. 初始化 lazy（建议放在 init.lua 较后位置，但必须在 rtp:prepend 之后）
require("lazy").setup("plugins") -- 或 require("lazy").setup({...})

require('lualine').setup {
  options = {
    icons_enabled = true,
    theme = 'auto',
    component_separators = { left = '', right = ''},
    section_separators = { left = '', right = ''},
    disabled_filetypes = {
      statusline = {},
      winbar = {},
    },
    ignore_focus = {},
    always_divide_middle = true,
    always_show_tabline = true,
    globalstatus = false,
    refresh = {
      statusline = 1000,
      tabline = 1000,
      winbar = 1000,
      refresh_time = 16, -- ~60fps
      events = {
        'WinEnter',
        'BufEnter',
        'BufWritePost',
        'SessionLoadPost',
        'FileChangedShellPost',
        'VimResized',
        'Filetype',
        'CursorMoved',
        'CursorMovedI',
        'ModeChanged',
      },
    }
  },
  sections = {
    lualine_a = {'mode'},
    lualine_b = {'branch', 'diff', 'diagnostics'},
    lualine_c = {'filename'},
    lualine_x = {'encoding', 'fileformat', 'filetype'},
    lualine_y = {'progress'},
    lualine_z = {'location'}
  },
  inactive_sections = {
    lualine_a = {},
    lualine_b = {},
    lualine_c = {'filename'},
    lualine_x = {'location'},
    lualine_y = {},
    lualine_z = {}
  },
  tabline = {},
  winbar = {},
  inactive_winbar = {},
  extensions = {}
}

require("nvim-tree").setup()
vim.keymap.set('n', '<C-n>', ':NvimTreeToggle<CR>')

require("ibl").setup()
-- 3. 你的其他配置...

-- 按 ESC 两次快速退出终端模式（在终端缓冲区中生效）
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { noremap = true })

-- 显示行号
vim.opt.number = true
-- 显示相对行号（便于使用 10j 这样的跳转命令）
vim.opt.relativenumber = true

-- 语法高亮
vim.cmd('syntax on')

-- 缩进设置（智能缩进，使用空格，一个Tab等于4个空格）
vim.opt.smartindent = true
vim.opt.expandtab = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4

-- 搜索时实时高亮，且忽略大小写
vim.opt.hlsearch = true
vim.opt.incsearch = true
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- 让退格键在行首、行尾也能正常使用
vim.opt.backspace = 'indent,eol,start'
vim.opt.cursorline = true    -- 高亮当前行
--vim.opt.termguicolors = true -- 启用真彩色，让主题色彩更准
