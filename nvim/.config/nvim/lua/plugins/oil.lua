vim.pack.add({
    { src = "https://github.com/stevearc/oil.nvim" },
})

function _G.get_oil_winbar()
    local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
    local dir = require("oil").get_current_dir(bufnr)
    if dir then
        return " " .. vim.fn.fnamemodify(dir, ":~")
    end
    return " " .. vim.api.nvim_buf_get_name(bufnr)
end

require("oil").setup({
    default_file_explorer = true,
    delete_to_trash = true,
    skip_confirm_for_simple_edits = true,
    constrain_cursor = "name",
    columns = {
        { "permissions", highlight = "Comment" },
        { "size",        align = "right",      highlight = "Comment" },
        { "mtime",       highlight = "Comment" },
    },
    win_options = {
        winbar = "%!v:lua.get_oil_winbar()",
    },
    keymaps = {
        ["<C-h>"] = false,
        ["<C-s>"] = false,
        ["<C-t>"] = false,
    },
    view_options = {
        show_hidden = true,
        is_always_hidden = function(name)
            return name == ".DS_Store"
        end,
    },
})

vim.keymap.set("n", "-", "<cmd>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<leader>pv", "<cmd>Oil<CR>", { desc = "Open parent directory" })
