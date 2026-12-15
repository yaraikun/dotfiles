return {
    "nvim-lualine/lualine.nvim",
    lazy = false,
    config = function()
        local custom_theme = require("lualine.themes.auto")
        for _, mode in pairs(custom_theme) do
            if mode.b and mode.c then
                mode.b = vim.deepcopy(mode.c)
            end
        end

        require("lualine").setup({
            options = {
                theme = custom_theme,
            },
            sections = {
                lualine_b = { "branch", "diff" },
                lualine_a = {},
                lualine_c = { "filename" },
                lualine_x = { "filetype" },
                lualine_y = { "diagnostics" },
                lualine_z = {},
            },
        })
    end,
}
