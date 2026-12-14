-- icons, replace web devicons typeshi
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()

require("config.pack").very_lazy({}, function()
    local ai = require("mini.ai")
    ai.setup({
        custom_textobjects = {
            f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
            c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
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
end)
