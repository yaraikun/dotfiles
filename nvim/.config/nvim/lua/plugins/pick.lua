local pick = require("mini.pick")

-- Window layout
local SCALE = {
    normal = { width = 0.65, height = 0.45 },
    preview = { width = 0.85, height = 0.75 },
}
local in_preview = false

local function centered_window(scale)
    local height = math.floor(vim.o.lines * scale.height)
    local width = math.floor(vim.o.columns * scale.width)
    return {
        relative = "editor",
        anchor = "NW",
        border = "rounded",
        height = height,
        width = width,
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
    }
end

local function toggle_preview()
    in_preview = not in_preview

    local state = pick.get_picker_state()
    local win = state and state.windows and state.windows.main
    if win then
        local scale = in_preview and SCALE.preview or SCALE.normal
        vim.api.nvim_win_set_config(win, centered_window(scale))
    end

    vim.api.nvim_feedkeys(vim.keycode("<F13>"), "t", false)
end

-- Reset size when a new picker opens
vim.api.nvim_create_autocmd("User", {
    pattern = "MiniPickStart",
    callback = function()
        in_preview = false
    end,
})

pick.setup({
    mappings = {
        move_down = "<C-j>",
        move_up = "<C-k>",
        scroll_down = "<C-d>",
        scroll_up = "<C-u>",
        delete_left = "", -- frees up <C-u> (or remap it to another key)
        toggle_preview = "<F13>",
        toggle_preview_resize = { char = "<C-p>", func = toggle_preview },
    },
    window = {
        config = function()
            return centered_window(SCALE.normal)
        end,
    },
})

vim.keymap.set("n", "<C-p>", function()
    if vim.fs.root(vim.fn.getcwd(), ".git") then
        pick.builtin.files({ tool = "git" })
    else
        pick.builtin.files()
    end
end)
vim.keymap.set("n", "<leader>pf", function() pick.builtin.files() end)
vim.keymap.set("n", "<leader>ps", function() pick.builtin.grep() end)
vim.keymap.set("n", "<leader>pws", function() pick.builtin.grep({ pattern = vim.fn.expand("<cword>") }) end)
vim.keymap.set("n", "<leader>pWs", function() pick.builtin.grep({ pattern = vim.fn.expand("<cWORD>") }) end)
vim.keymap.set("n", "<leader>vh", function() pick.builtin.help() end)
