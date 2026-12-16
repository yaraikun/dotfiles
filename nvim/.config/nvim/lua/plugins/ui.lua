return {
  {
    "rose-pine/neovim",
    lazy = false,
    priority = 1000,
    config = function()
      require("rose-pine").setup({
        styles = {
          transparency = true,
        },
      })
      vim.cmd("colorscheme rose-pine")
    end,
  },
  {
    "nvim-mini/mini.nvim",
    lazy = false,
    priority = 900,
    config = function()
      require("mini.icons").setup()
      MiniIcons.mock_nvim_web_devicons()
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    lazy = false,
    config = function()
      local custom_theme = require("lualine.themes.auto")
      for _, mode in pairs(custom_theme) do
        if mode.b and mode.c then
          mode.b = vim.deepcopy(mode.c)
        end
      end

      require("lualine").setup({
        options = {
          theme = custom_theme,
        },
        sections = {
          lualine_b = { "branch", "diff" },
          lualine_a = {},
          lualine_c = { "filename" },
          lualine_x = { "filetype" },
          lualine_y = {
            {
              "diagnostics",
              sources = { "nvim_workspace_diagnostic" },
            },
          },
          lualine_z = {},
        },
      })
    end,
  },
  {
    "rachartier/tiny-cmdline.nvim",
    event = "VeryLazy",
    config = function()
      require("tiny-cmdline").setup({
        on_reposition = require("tiny-cmdline").adapters.blink,
      })

      require("vim._core.ui2").enable({})
    end,
  },
  {
    name = "mini-ui",
    virtual = true,
    event = "VeryLazy",
    dependencies = {
      "mini.nvim",
    },
    config = function()
      require("mini.indentscope").setup({
        symbol = "│",
        draw = {
          animation = require("mini.indentscope").gen_animation.none(),
        },
      })

      local hipatterns = require("mini.hipatterns")
      hipatterns.setup({
        highlighters = {
          hex_color = hipatterns.gen_highlighter.hex_color(),
          fixme     = { pattern = "FIXME", group = "MiniHipatternsFixme" },
          hack      = { pattern = "HACK", group = "MiniHipatternsHack" },
          todo      = { pattern = "TODO", group = "MiniHipatternsTodo" },
          note      = { pattern = "NOTE", group = "MiniHipatternsNote" },
        },
      })
    end,
  },
}
