return {
    {
        "rachartier/tiny-cmdline.nvim",
        event = "VeryLazy",
        config = function()
            require("tiny-cmdline").setup({
                on_reposition = require("tiny-cmdline").adapters.blink,
            })

            require("vim._core.ui2").enable({})
        end,
    },
    {
        name = "mini-ui",
        virtual = true,
        event = "VeryLazy",
        dependencies = {
            "mini.nvim",
        },
        config = function()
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
        end,
    },
}
