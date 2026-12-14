require("config.pack").very_lazy({
    { src = "https://github.com/vyfor/cord.nvim" },
}, function()
    require("cord").setup({
        display = {
            theme = "minecraft",
        },
        buttons = {
            {
                label = "View Repository",
                url = function(opts)
                    return opts.repo_url
                end,
            },
        },
        advanced = {
            discord = {
                reconnect = {
                    enabled = true,
                },
            },
        },
        editor = {
            client = "vim",
        },
        extensions = {
            "local_time",
        },
    })
end)
