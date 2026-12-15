return {
    "stevearc/conform.nvim",
    keys = {
        {
            "<leader>f",
            function()
                require("conform").format({
                    async = true,
                    lsp_format = "fallback",
                })
            end,
            mode = { "n", "v" },
            desc = "Format buffer or range",
        },
    },
    config = function()
        local web = { "vp_fmt", "prettierd", "prettier", stop_after_first = true }

        require("conform").setup({
            formatters = {
                vp_fmt = {
                    command = require("conform.util").from_node_modules("vp"),
                    args = { "fmt", "--stdin-filepath", "$FILENAME" },
                    -- run from the package.json that depends on vite-plus; none found = skipped, falls through to prettier
                    cwd = function(_, ctx)
                        return vim.fs.root(ctx.dirname, function(name, path)
                            return name == "package.json"
                                and vim.fn.readblob(path .. "/" .. name):find('"vite%-plus"') ~= nil
                        end)
                    end,
                    require_cwd = true,
                },
                ["clang-format"] = {
                    prepend_args = {
                        "--style={BasedOnStyle: LLVM, IndentWidth: 4, TabWidth: 4, ColumnLimit: 80}",
                    },
                },
            },

            formatters_by_ft = {
                c = { "clang-format" },
                javascript = web,
                javascriptreact = web,
                typescript = web,
                typescriptreact = web,
                json = web,
                jsonc = web,
                css = web,
            },

            -- -- Taxing on performance
            -- format_on_save = {
            --     timeout_ms = 5000,
            --     lsp_format = "fallback",
            -- },
        })
    end,
}
