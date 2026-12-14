-- Built-in plugins
vim.g.loaded_gzip = 1
vim.g.loaded_tarPlugin = 1
vim.g.loaded_zipPlugin = 1
vim.g.loaded_matchit = 1
vim.g.loaded_tutor_mode_plugin = 1
vim.g.loaded_2html_plugin = 1

-- Line Numbers
vim.opt.nu = true
vim.opt.relativenumber = true

-- Column
vim.opt.colorcolumn = "100"
vim.opt.signcolumn = "yes"

-- Round Border
vim.opt.winborder = "rounded"

-- Indent
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.wrap = false
vim.opt.smartindent = true

-- Default Splits
vim.opt.inccommand = "split"
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.laststatus = 3 -- keep one status bar over many splits

-- Search and Grep
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true

-- Boilerplate
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.shell = "/bin/bash"
vim.o.cmdheight = 0

-- Undo
local undodir = os.getenv("HOME") .. "/.vim/undodir"
if vim.fn.isdirectory(undodir) == 0 then
    vim.fn.mkdir(undodir, "p")
end
vim.opt.undodir = undodir
vim.opt.undofile = true
vim.opt.autoread = true

-- Navigation
vim.opt.isfname:append("@-@")
vim.opt.guicursor = ""
vim.opt.scrolloff = 8
