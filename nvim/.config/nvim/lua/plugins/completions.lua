require("config.pack").very_lazy({
    { src = "https://github.com/saghen/blink.cmp",            version = vim.version.range("*") },
    { src = "https://github.com/rafamadriz/friendly-snippets" },
}, function()
    require("blink.cmp").setup({
        signature = {
            enabled = true,
        },
        keymap = {
            preset = "default",
            ["<tab>"] = { "accept", "fallback" },
            ["<c-space>"] = { "show" },
            ["<C-j>"] = { "select_next", "fallback" },
            ["<C-k>"] = { "select_prev", "fallback" },
        },
        fuzzy = {
            implementation = "rust",
        },
        completion = {
            ghost_text = {
                enabled = true,
            },
            menu = {
                auto_show = false,
            },
            documentation = {
                auto_show = true,
            },
        },
        cmdline = {
            keymap = { preset = "inherit" },
            completion = { menu = { auto_show = true } },
        },
    })
end)
