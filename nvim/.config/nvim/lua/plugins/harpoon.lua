return {
    "ThePrimeagen/harpoon",
    version = "harpoon2",
    dependencies = {
        "nvim-lua/plenary.nvim",
    },
    keys = {
        {"<leader>a", function() require("harpoon"):list():add() end,},
        {"<C-e>", function() local h = require("harpoon") h.ui:toggle_quick_menu(h:list()) end,},
        {"<C-h>", function() require("harpoon"):list():select(1) end,},
        {"<C-n>", function() require("harpoon"):list():select(2) end,},
        {"<C-s>", function() require("harpoon"):list():select(3) end,},
        {"<C-t>", function() require("harpoon"):list():select(4) end,},
    },
    config = function()
        require("harpoon"):setup()
    end,
}
