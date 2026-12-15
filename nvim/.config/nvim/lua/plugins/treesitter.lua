return {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    dependencies = {
        {
            "nvim-treesitter/nvim-treesitter-textobjects",
            version = "main",
        },
    },
    config = function()
        local treesitter = require("nvim-treesitter")

        treesitter.setup({
            install_dir = vim.fn.stdpath("data") .. "/site",
        })

        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
            callback = function(args)
                if pcall(vim.treesitter.start, args.buf) then
                    vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end,
        })

        vim.api.nvim_create_user_command("TS", function()
            local ft = vim.bo.filetype
            local lang = vim.treesitter.language.get_lang(ft) or ft
            if lang == "" then
                vim.notify("No filetype detected for current buffer", vim.log.levels.WARN)
                return
            end
            treesitter.install({ lang })
        end, { desc = "Install Tree-sitter parser for current buffer" })
    end,
}
