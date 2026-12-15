return {
    {
        "nvim-mini/mini.nvim",
        lazy = false,
        priority = 900,
        config = function()
            require("mini.icons").setup()
            MiniIcons.mock_nvim_web_devicons()
        end,
    },
    {
        name = "mini-editing",
        virtual = true,
        event = "VeryLazy",
        dependencies = {
            "mini.nvim",
        },
        config = function()
            local ai = require("mini.ai")
            ai.setup({
                custom_textobjects = {
                    f = ai.gen_spec.treesitter({
                        a = "@function.outer",
                        i = "@function.inner",
                    }),
                    c = ai.gen_spec.treesitter({
                        a = "@class.outer",
                        i = "@class.inner",
                    }),
                },
            })
            require("mini.align").setup()
            require("mini.surround").setup()
            require("mini.jump").setup()
            require("mini.splitjoin").setup({
                mappings = {
                    toggle = "<leader>m",
                },
            })
        end,
    },
}
