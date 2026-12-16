vim.loader.enable()

require("config.keymaps")
require("config.options")
require("config.commands")
require("config.auto-commands")

require("config.pack").setup("plugins")
