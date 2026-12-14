vim.pack.add({
    { src = "https://github.com/stevearc/oil.nvim" },
})

local M = {}

local function set_winbar_hl()
    local wb = vim.api.nvim_get_hl(0, { name = "WinBar", link = false })
    vim.api.nvim_set_hl(0, "OilWinBar", {
        fg = wb.fg,
        bg = "NONE",
        bold = wb.bold,
    })
end

set_winbar_hl()
vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("oil_winbar_hl", { clear = true }),
    callback = set_winbar_hl,
})

local function format_available(dir)
    local stat = vim.uv.fs_statfs(dir)
    if not stat or not stat.bavail or not stat.bsize then
        return ""
    end

    local bytes = stat.bavail * stat.bsize
    local units = { "B", "KiB", "MiB", "GiB", "TiB" }
    local idx = 1
    while bytes >= 1024 and idx < #units do
        bytes = bytes / 1024
        idx = idx + 1
    end

    return string.format(" (%d %s available)", math.floor(bytes), units[idx])
end

function M.winbar()
    local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
    local dir = require("oil").get_current_dir(bufnr)
    if dir then
        local path = dir == "/" and "/" or dir:gsub("/$", "")
        return (" " .. path .. ":" .. format_available(dir)):gsub("%%", "%%%%")
    end
    return (" " .. vim.api.nvim_buf_get_name(bufnr)):gsub("%%", "%%%%")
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
        winbar = "%!v:lua.require'plugins.oil'.winbar()",
        winhighlight = "WinBar:OilWinBar,WinBarNC:OilWinBar",
    },
    keymaps = {
        ["<C-c>"] = false,
        ["<C-p>"] = false,
        ["<C-h>"] = false,
        ["<C-s>"] = false,
        ["<C-t>"] = false,
    },
    view_options = {
        show_hidden = true,
        is_always_hidden = function(name)
            return name == ".." or name == ".DS_Store"
        end,
    },
})

vim.keymap.set("n", "-", "<cmd>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<leader>pv", "<cmd>Oil<CR>", { desc = "Open parent directory" })

return M
