local pack = require("config.pack")

pack.very_lazy({
    { src = "https://github.com/lewis6991/gitsigns.nvim" },
    { src = "https://github.com/smnatale/remark.nvim" },
}, function()
    require("gitsigns").setup({
        current_line_blame = true,
    })

    require("remark").setup({
        open = "current",
        github = {
            mode = "run",
            open = true,
        },
    })
end)

local load_diffbandit = pack.loader({
    { src = "https://github.com/CoreyKaylor/diffbandit.nvim" },
}, function()
    require("diffbandit").setup({
        git = {
            panel = {
                width = 30,
                view = "tree",
            },
        },
    })
end)

vim.keymap.set("n", "<leader>db", function()
    load_diffbandit()
    vim.cmd("DiffBanditCommitPanel")
end, { silent = true })

vim.keymap.set("n", "<leader>rc", ":RemarkComment<cr>", { silent = true })
vim.keymap.set("v", "<leader>rc", ":'<,'>RemarkComment<cr>", { silent = true })
vim.keymap.set("n", "<leader>rd", ":RemarkDone<cr>", { silent = true })
