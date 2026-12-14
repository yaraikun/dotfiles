vim.pack.add({
    { src = "https://github.com/selimacerbas/kitehost.nvim" },
    { src = "https://github.com/selimacerbas/mdkite.nvim" },
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    once = true,
    callback = function()
        require("mdkite").setup({
            instance_mode = "takeover", -- "takeover" (one tab) or "multi" (tab per instance)
            port = 0,                   -- 0 = auto (8421 for takeover, OS-assigned for multi)
            open_browser = true,
            default_theme = "dark",     -- "dark" or "light"
            debounce_ms = 300,
        })
    end,
})
