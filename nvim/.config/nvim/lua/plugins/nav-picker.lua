return {
  name = "mini-pick",
  virtual = true,
  lazy = false,
  dependencies = {
    "mini.nvim",
  },
  config = function()
    local pick = require("mini.pick")
    local preview = require("extensions.pick.preview")
    local pick_harpoon = require("extensions.pick.harpoon")

    preview.setup()

    pick.setup({
      mappings = {
        move_down = "<C-j>",
        move_up = "<C-k>",
        scroll_down = "<C-d>",
        scroll_up = "<C-u>",
        delete_left = "",
        choose_marked = "<M-q>",
        toggle_preview = preview.TOGGLE_PREVIEW_KEY,
        toggle_preview_resize = { char = "<C-p>", func = preview.toggle },
        add_marked_to_harpoon = { char = "<M-h>", func = pick_harpoon.add_marked },
      },
      window = {
        config = preview.window_config,
      },
    })

    require("extensions.pick.health")

    local function grep_expand(expr)
      local pattern = vim.fn.expand(expr)
      pick.builtin.grep({
        pattern = pattern ~= "" and pattern or nil,
        method = "plain",
      })
    end

    vim.keymap.set("n", "<C-p>", function()
      local is_git_repo = vim.fn.executable("git") == 1
        and vim.fs.root(vim.fn.getcwd(), ".git") ~= nil
      if is_git_repo then
        pick.builtin.files({ tool = "git" })
      else
        pick.builtin.files()
      end
    end, { desc = "Pick project files" })
    vim.keymap.set("n", "<leader>pf",  function() pick.builtin.files() end)
    vim.keymap.set("n", "<leader>ps",  function() pick.builtin.grep() end)
    vim.keymap.set("n", "<leader>pws", function() grep_expand("<cword>") end)
    vim.keymap.set("n", "<leader>pWs", function() grep_expand("<cWORD>") end)
    vim.keymap.set("n", "<leader>vh",  function() pick.builtin.help() end)
  end,
}
