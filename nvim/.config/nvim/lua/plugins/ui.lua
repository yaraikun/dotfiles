require("config.pack").very_lazy({
    { src = "https://github.com/rachartier/tiny-cmdline.nvim" },
}, function()
    require("tiny-cmdline").setup({
        on_reposition = require("tiny-cmdline").adapters.blink,
    })

    require("mini.indentscope").setup({
        symbol = "│",
        draw = {
            animation = require("mini.indentscope").gen_animation.none(),
        },
    })

    local hipatterns = require("mini.hipatterns")
    hipatterns.setup({
        highlighters = {
            hex_color = hipatterns.gen_highlighter.hex_color(),
            fixme = { pattern = "FIXME", group = "MiniHipatternsFixme" },
            hack = { pattern = "HACK", group = "MiniHipatternsHack" },
            todo = { pattern = "TODO", group = "MiniHipatternsTodo" },
            note = { pattern = "NOTE", group = "MiniHipatternsNote" },
        },
    })

    require("vim._core.ui2").enable({})
end)
