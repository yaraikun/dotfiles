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
    local dired = require("oil.dired")

    local function guard_prefix_delete(key)
      local col = vim.api.nvim_win_get_cursor(0)[2]
      local line = vim.api.nvim_get_current_line()
      local id_prefix = line:match("^(/%d+ )")
      if not id_prefix then
        return key
      end

      local count = math.max(1, vim.v.count)
      if col <= #id_prefix then
        return ""
      end
      if key == "X" and (col - count) < #id_prefix then
        local allowed = col - #id_prefix
        return allowed > 0 and (tostring(allowed) .. "X") or ""
      end
      return key
    end

    require("oil").setup({
      default_file_explorer = true,
      delete_to_trash = true,
      skip_confirm_for_simple_edits = true,
      constrain_cursor = "name",
      columns = {},
      win_options = {
        signcolumn = "yes:2",
        winbar = "%!v:lua.require'oil.dired'.winbar()",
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
            return guard_prefix_delete("<BS>")
          end,
          mode = "i",
          expr = true,
        },
        ["X"] = {
          function()
            return guard_prefix_delete("X")
          end,
          mode = "n",
          expr = true,
        },
        ["<leader>e"] = {
          desc = "Open current directory in Finder",
          callback = function()
            local dir = require("oil").get_current_dir()
            if dir then
              vim.ui.open(dir)
            end
          end,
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
