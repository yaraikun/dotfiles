local M = {}

M.get = require("config.pack").loader({
    { src = "https://github.com/nvim-lua/plenary.nvim" },
    { src = "https://github.com/ThePrimeagen/harpoon", version = "harpoon2" },
}, function()
    local harpoon = require("harpoon")
    harpoon:setup()
    return harpoon
end)

vim.keymap.set("n", "<leader>a", function() M.get():list():add() end)
vim.keymap.set("n", "<C-e>", function()
    local h = M.get()
    h.ui:toggle_quick_menu(h:list())
end)
vim.keymap.set("n", "<C-h>", function() M.get():list():select(1) end)
vim.keymap.set("n", "<C-n>", function() M.get():list():select(2) end)
vim.keymap.set("n", "<C-s>", function() M.get():list():select(3) end)
vim.keymap.set("n", "<C-t>", function() M.get():list():select(4) end)

return M
