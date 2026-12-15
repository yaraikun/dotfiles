return {
    {
        "lewis6991/gitsigns.nvim",
        event = "VeryLazy",
        opts = {
            current_line_blame = true,
        },
    },
    {
        "smnatale/remark.nvim",
        event = "VeryLazy",
        keys = {
            { "<leader>rc", ":RemarkComment<cr>",      silent = true },
            { "<leader>rc", ":'<,'>RemarkComment<cr>", mode = "v",   silent = true },
            { "<leader>rd", ":RemarkDone<cr>",         silent = true },
        },
        opts = {
            open = "current",
            github = {
                mode = "run",
                open = true,
            },
        },
    },
    {
        "CoreyKaylor/diffbandit.nvim",
        cmd = "DiffBanditCommitPanel",
        keys = {
            { "<leader>db", "<cmd>DiffBanditCommitPanel<cr>", silent = true },
        },
        opts = {
            git = {
                panel = {
                    width = 30,
                    view = "tree",
                },
            },
        },
    },
}
