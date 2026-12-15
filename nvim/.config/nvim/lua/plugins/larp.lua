return {

"vyfor/cord.nvim",
event = "VeryLazy",
opts = {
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
},

}
