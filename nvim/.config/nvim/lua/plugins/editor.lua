return {
  {
    name = "mini-editing",
    virtual = true,
    event = "VeryLazy",
    dependencies = {
      "mini.nvim",
    },
    config = function()
      local ai = require("mini.ai")
      ai.setup({
        custom_textobjects = {
          f = ai.gen_spec.treesitter({
            a = "@function.outer",
            i = "@function.inner",
          }),
          c = ai.gen_spec.treesitter({
            a = "@class.outer",
            i = "@class.inner",
          }),
        },
      })
      require("mini.align").setup()
      require("mini.surround").setup()
      require("mini.jump").setup()
      require("mini.splitjoin").setup({
        mappings = {
          toggle = "<leader>m",
        },
      })
    end,
  },
  {
    "ThePrimeagen/harpoon",
    version = "harpoon2",
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
    keys = {
      {
        "<leader>a",
        function()
          require("harpoon"):list():add()
        end,
      },
      {
        "<C-e>",
        function()
          local h = require("harpoon")
          h.ui:toggle_quick_menu(h:list())
        end,
      },
      {
        "<C-h>",
        function()
          require("harpoon"):list():select(1)
        end,
      },
      {
        "<C-n>",
        function()
          require("harpoon"):list():select(2)
        end,
      },
      {
        "<C-s>",
        function()
          require("harpoon"):list():select(3)
        end,
      },
      {
        "<C-t>",
        function()
          require("harpoon"):list():select(4)
        end,
      },
    },
    config = function()
      require("harpoon"):setup()
    end,
  },
  {
    "stevearc/quicker.nvim",
    event = "VeryLazy",
    opts = {
      keys = {
        {
          ">",
          function()
            require("quicker").expand({
              before = 2,
              after = 2,
              add_to_existing = true,
            })
          end,
          desc = "Expand quickfix context",
        },
        {
          "<",
          function()
            require("quicker").collapse()
          end,
          desc = "Collapse quickfix context",
        },
      },
    },
  },
}
