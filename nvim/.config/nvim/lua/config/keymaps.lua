-- Default Default
vim.g.mapleader = " "
vim.keymap.set("i", "<C-c>", "<Esc>") -- anti-arthritis
vim.keymap.set("n", "Q", "<nop>")     -- stop accidentally closing

-- Netrw
vim.keymap.set("n", "<leader>pv", vim.cmd.Ex)

-- Some Cool Text-Editing Magic
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv")
vim.keymap.set("n", "J", "mzJ`z")

-- Center While Navigating
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")

-- Yank Hell
vim.keymap.set({ "n", "v" }, "<leader>p", [["_dP]]) -- paste over selection without yanking
vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]])  -- delete without yanking
vim.keymap.set({ "n", "v" }, "<leader>y", [["+y]])  -- yank to clipboard

-- Anti-Arthritis
vim.keymap.set("n", "<C-k>", "<cmd>cnext<CR>zz")
vim.keymap.set("n", "<C-j>", "<cmd>cprev<CR>zz")
vim.keymap.set("n", "<leader>k", "<cmd>lnext<CR>zz")
vim.keymap.set("n", "<leader>j", "<cmd>lprev<CR>zz")

-- Stolen From Prime
vim.keymap.set("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]])
vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true })
vim.keymap.set("n", "<leader><leader>", function()
    vim.cmd("so")
end)

-- UndoTree
vim.keymap.set("n", "<leader>u", function()
    vim.cmd.packadd("nvim.undotree")
    require("undotree").open()
end)
vim.keymap.set("n", "U", "<c-r>", { silent = true })

-- Increment Decrement (experiment, will probably remove)
vim.keymap.set("n", "<leader>a", "<C-a>")

-- Clear
vim.keymap.set("n", "<C-q>", function()
    local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1) -- multicursor
    vim.cmd.nohlsearch()                              -- search highlight
end)
