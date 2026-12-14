-- mini actually kinda good
require("config.pack").add({
    { src = "https://github.com/nvim-mini/mini.nvim" },
})

-- Auto Load Files (stole from random dude's config kebiBGit/neovim)
local plugin_dir = vim.fn.stdpath("config") .. "/lua/plugins"

local function load_plugin(name)
    local ok, err = pcall(require, "plugins." .. name)
    if not ok then
        vim.notify(
            "Failed to load plugin config: plugins." .. name .. "\n" .. err,
            vim.log.levels.ERROR
        )
    end
end

-- Auto Load Directories (took an hour to fix. please don't break.)
local modules = {}
for entry, kind in vim.fs.dir(plugin_dir) do
    local path = plugin_dir .. "/" .. entry
    if kind == "link" then
        local stat = vim.uv.fs_stat(path)
        kind = stat and stat.type or kind
    end

    if kind == "file" and entry:match("%.lua$") and entry ~= "init.lua" then
        local name = entry:gsub("%.lua$", "")
        table.insert(modules, name)
    elseif kind == "directory" and vim.uv.fs_stat(path .. "/init.lua") then
        table.insert(modules, entry)
    end
end

table.sort(modules)

for _, name in ipairs(modules) do
    load_plugin(name)
end
