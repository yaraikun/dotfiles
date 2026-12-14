require("config.pack").on_event({
    { src = "https://github.com/selimacerbas/kitehost.nvim" },
    { src = "https://github.com/selimacerbas/mdkite.nvim" },
}, "FileType", function()
    require("mdkite").setup({
        instance_mode = "takeover", -- "takeover" (one tab) or "multi" (tab per instance)
        port = 0,                   -- 0 = auto (8421 for takeover, OS-assigned for multi)
        open_browser = true,
        default_theme = "dark",     -- "dark" or "light"
        debounce_ms = 300,
    })
end, "markdown")
