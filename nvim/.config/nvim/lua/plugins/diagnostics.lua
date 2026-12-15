return {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = { "LspAttach", "DiagnosticChanged" },
    init = function()
        vim.diagnostic.config({
            underline = {
                severity = { min = vim.diagnostic.severity.INFO },
            },
            virtual_text = false,
            update_in_insert = false,
            severity_sort = true,
            signs = {
                text = {
                    [vim.diagnostic.severity.ERROR] = "",
                    [vim.diagnostic.severity.WARN] = "",
                    [vim.diagnostic.severity.HINT] = "",
                    [vim.diagnostic.severity.INFO] = "",
                },
            },
        })

        vim.keymap.set("n", "<leader>vd", function()
            vim.diagnostic.open_float()
        end)

        vim.keymap.set("n", "<leader>vdy", function()
            local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
            local diags = vim.diagnostic.get(0, { lnum = lnum })
            if #diags == 0 then
                vim.notify("No diagnostic on current line", vim.log.levels.INFO)
                return
            end

            local file = vim.fn.expand("%:.")
            if file == "" then
                file = "[No Name]"
            end

            local messages = {}
            for _, d in ipairs(diags) do
                table.insert(messages, string.format("%s:%d: %s", file, d.lnum + 1, d.message))
            end

            local text = table.concat(messages, "\n")
            vim.fn.setreg("+", text)
            vim.notify("Yanked diagnostic to clipboard", vim.log.levels.INFO)
        end)
    end,
    opts = {
        preset = "classic",
        options = {
            use_icons_from_diagnostic = true,
            multilines = {
                enabled = true,
            },
        },
    },
}
