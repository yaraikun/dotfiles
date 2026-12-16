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
