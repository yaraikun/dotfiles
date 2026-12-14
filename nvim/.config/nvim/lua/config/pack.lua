local M = {}

local CONFIRM = false

local function spec_names(specs)
    local names = {}
    for _, spec in ipairs(specs) do
        local src = type(spec) == "string" and spec or spec.src
        local fallback = src:match("([^/]+)$"):gsub("%.git$", "")
        local name = (type(spec) == "table" and spec.name) or fallback
        table.insert(names, name)
    end
    return names
end

local function register_lazy(specs)
    if not specs or #specs == 0 then
        return {}
    end
    vim.pack.add(specs, { confirm = CONFIRM, load = function() end })
    return spec_names(specs)
end

local function packadd_all(names)
    for _, name in ipairs(names) do
        vim.cmd.packadd(name)
    end
end

function M.add(specs)
    vim.pack.add(specs, { confirm = CONFIRM })
end

function M.very_lazy(specs, fn)
    local names = register_lazy(specs)
    vim.api.nvim_create_autocmd("UIEnter", {
        once = true,
        callback = vim.schedule_wrap(function()
            packadd_all(names)
            fn()
        end),
    })
end

function M.on_event(specs, events, fn, pattern)
    local names = register_lazy(specs)
    vim.api.nvim_create_autocmd(events, {
        pattern = pattern,
        once = true,
        callback = function()
            packadd_all(names)
            fn()
        end,
    })
end

function M.loader(specs, fn)
    local names = register_lazy(specs)
    local loaded = false
    local value = nil
    return function()
        if not loaded then
            loaded = true
            packadd_all(names)
            value = fn()
        end
        return value
    end
end

return M
