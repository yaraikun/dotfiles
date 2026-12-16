return {
  "stevearc/oil.nvim",
  lazy = false,
  dependencies = {
    "refractalize/oil-git-status.nvim",
  },
  keys = {
    { "-",          "<cmd>Oil<CR>", desc = "Open parent directory" },
    { "<leader>pv", "<cmd>Oil<CR>", desc = "Open parent directory" },
  },
  config = function()
    local dired = require("extensions.oil.dired")

    require("oil").setup({
      default_file_explorer = true,
      delete_to_trash = true,
      skip_confirm_for_simple_edits = true,
      constrain_cursor = "name",
      columns = {},
      win_options = {
        signcolumn = "yes:2",
        winbar = "%!v:lua.require'extensions.oil.dired'.winbar()",
        winhighlight = "WinBar:OilWinBar,WinBarNC:OilWinBar",
      },
      keymaps = {
        ["<C-c>"] = false,
        ["<C-p>"] = false,
        ["<C-h>"] = false,
        ["<C-s>"] = false,
        ["<C-t>"] = false,
        ["J"] = { "<nop>", mode = { "n" } },
        ["gJ"] = { "<nop>", mode = { "n", "v" } },
        ["<BS>"] = {
          function()
            return dired.guard_prefix_delete("<BS>")
          end,
          mode = "i",
          expr = true,
        },
        ["X"] = {
          function()
            return dired.guard_prefix_delete("X")
          end,
          mode = "n",
          expr = true,
        },
        ["<leader>e"] = {
          desc = "Open current directory in Finder",
          callback = dired.open_in_finder,
        },
      },
      view_options = {
        show_hidden = true,
        is_always_hidden = function(name)
          return name == ".." or name == ".DS_Store"
        end,
        highlight_filename = dired.highlight_filename,
      },
    })

    require("oil-git-status").setup({
      show_ignored = false,
    })

    dired.setup()
  end,
}
