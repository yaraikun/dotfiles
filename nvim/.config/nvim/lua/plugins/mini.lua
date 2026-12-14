vim.pack.add({
    { src = "https://github.com/rachartier/tiny-cmdline.nvim" },
})

local ai = require("mini.ai")
ai.setup({
    -- treesitter textobjects af/if function, ac/ic class
    custom_textobjects = {
        f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
    },
})

require("mini.align").setup()

-- auto pairs (fucking hate autopairs)
-- require("mini.pairs").setup()

-- access to surround keymaps sa,sd,sc etc
require("mini.surround").setup()

-- better jump capabilities
require("mini.jump").setup()

-- toggle formatting of brackets
require("mini.splitjoin").setup({
    mappings = {
        toggle = "<leader>m",
    },
})

-- icons, replace web devicons typeshi
require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()
