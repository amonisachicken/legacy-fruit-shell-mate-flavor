return {
  -- 这里将放置你的插件配置
  -- 示例：先添加一个主题插件测试
  {
    "folke/tokyonight.nvim",
    lazy = true, -- 让它立即加载（主题通常需要）
    priority = 1000, -- 确保在其他插件之前加载
    config = function()
      vim.cmd.colorscheme("tokyonight")
    end,
  },
  {
    'nvim-lualine/lualine.nvim',
    lazy = false, -- 让它立即加载（主题通常需要）
    dependencies = { 'nvim-tree/nvim-web-devicons' }
  },
 {
    "nvim-tree/nvim-tree.lua",
    version = "*",
    lazy = false,
    dependencies = {
    "nvim-tree/nvim-web-devicons",
    },
    config = function()
    require("nvim-tree").setup {}
    end,
  },
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    ---@module "ibl"
    ---@type ibl.config
    opts = {},
  },
  {
  "junegunn/seoul256.vim",
  priority = 1000,
  lazy = false, -- 让它立即加载（主题通常需要）
  config = function()
    vim.g.seoul256_background = 233 -- 背景色深度 (233-239)
    vim.cmd.colorscheme("seoul256")
  end,
}
}
