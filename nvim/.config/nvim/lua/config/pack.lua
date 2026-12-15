local M = {}

local CONFIRM = false
local DEFAULT_PRIORITY = 50
local EVENT_TRIGGERS = {
    FileType = "BufReadPost",
    BufReadPost = "BufReadPre",
}
local KEY_OPT_SKIP = {
    [1] = true,
    [2] = true,
    mode = true,
    ft = true,
}

local plugins = {}
local order = {}
local loaded = {}
local loading = {}
local cleanups = {}
local topmods_cache = {}
local did_ftdetect = {}
local virtual_id = 0
local loader_installed = false

M.plugins = plugins

local function is_enabled(spec)
    if spec.enabled == nil then
        return true
    end
    if type(spec.enabled) == "function" then
        return spec.enabled() == true
    end
    return spec.enabled == true
end

local function expand_src(ref)
    if type(ref) ~= "string" or ref == "" then
        return nil
    end
    if ref:match("^https?://") or ref:match("^git@") or ref:sub(1, 1) == "/" then
        return ref
    end
    if ref:find("/", 1, true) then
        return "https://github.com/" .. ref
    end
    return nil
end

local function norm_name(name)
    local norm = name:lower()
        :gsub("^n?vim%-", "")
        :gsub("%.n?vim$", "")
        :gsub("[%.%-]lua", "")
        :gsub("[^a-z]+", "")
    return norm
end

local function repo_name(src)
    local name = src:match("([^/]+)$"):gsub("%.git$", "")
    return name
end

local function to_list(val)
    if val == nil then
        return {}
    end
    if type(val) == "table" and not val.event then
        return val
    end
    return { val }
end

local function scan_topmods(dir)
    if topmods_cache[dir] then
        return topmods_cache[dir]
    end
    local mods = {}
    local handle = vim.uv.fs_scandir(dir .. "/lua")
    while handle do
        local name, kind = vim.uv.fs_scandir_next(handle)
        if not name then
            break
        end
        local path = dir .. "/lua/" .. name
        if not kind then
            local stat = vim.uv.fs_stat(path)
            kind = stat and stat.type or nil
        end
        local mod
        if name:sub(-4) == ".lua" then
            mod = name:sub(1, -5)
        elseif kind == "directory" or kind == "link" then
            mod = name
        end
        if mod then
            mods[mod] = true
        end
    end
    topmods_cache[dir] = mods
    return mods
end

local function infer_main(plugin)
    if plugin.main then
        return plugin.main
    end
    if not plugin.path then
        return plugin.name
    end
    local target = norm_name(plugin.name)
    local mods = vim.tbl_keys(scan_topmods(plugin.path))
    for _, mod in ipairs(mods) do
        if norm_name(mod) == target then
            return mod
        end
    end
    if #mods == 1 then
        return mods[1]
    end
    return plugin.name
end

local function add_cleanup(name, fn)
    cleanups[name] = cleanups[name] or {}
    table.insert(cleanups[name], fn)
end

local function run_cleanups(name)
    local list = cleanups[name]
    if not list then
        return
    end
    cleanups[name] = nil
    for _, fn in ipairs(list) do
        pcall(fn)
    end
end

local function parse_key(entry)
    if type(entry) == "string" then
        return {
            lhs = entry,
            modes = { "n" },
            opts = {},
        }
    end
    local opts = {}
    for k, v in pairs(entry) do
        if not KEY_OPT_SKIP[k] then
            opts[k] = v
        end
    end
    local mode = entry.mode or "n"
    local modes = type(mode) == "table" and mode or { mode }
    return {
        lhs = entry[1],
        rhs = entry[2],
        modes = modes,
        ft = entry.ft,
        opts = opts,
    }
end

local function set_real_key(key, buf)
    if key.rhs == nil or key.rhs == false then
        return
    end
    local opts = vim.deepcopy(key.opts)
    opts.buffer = buf
    for _, mode in ipairs(key.modes) do
        vim.keymap.set(mode, key.lhs, key.rhs, opts)
    end
end

local function install_keys(plugin)
    for _, entry in ipairs(plugin.keys or {}) do
        local key = parse_key(entry)
        if key.rhs ~= nil and key.rhs ~= false then
            if key.ft then
                local fts = to_list(key.ft)
                for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                    if vim.api.nvim_buf_is_loaded(buf)
                        and vim.tbl_contains(fts, vim.bo[buf].filetype)
                    then
                        set_real_key(key, buf)
                    end
                end
                vim.api.nvim_create_autocmd("FileType", {
                    pattern = fts,
                    callback = function(ev)
                        set_real_key(key, ev.buf)
                    end,
                })
            else
                set_real_key(key)
            end
        end
    end
end

local function source_ftdetect(dir)
    if not dir or did_ftdetect[dir] then
        return
    end
    did_ftdetect[dir] = true
    local root = dir .. "/ftdetect"
    if not vim.uv.fs_stat(root) then
        return
    end
    local files = {}
    for name, kind in vim.fs.dir(root) do
        local ext = name:sub(-4)
        if (kind == "file" or kind == "link") and (ext == ".lua" or ext == ".vim") then
            table.insert(files, root .. "/" .. name)
        end
    end
    table.sort(files)
    if #files == 0 then
        return
    end
    vim.cmd("augroup filetypedetect")
    for _, file in ipairs(files) do
        pcall(vim.cmd.source, file)
    end
    vim.cmd("augroup END")
end

local function get_augroups(event)
    local groups = {}
    for _, autocmd in ipairs(vim.api.nvim_get_autocmds({ event = event })) do
        if autocmd.group_name then
            groups[autocmd.group_name] = true
        end
    end
    return groups
end

local function capture_event_state(event, buf, data)
    local state = {}
    local cur = event
    local cur_data = data
    while cur do
        table.insert(state, 1, {
            event = cur,
            exclude = cur ~= "FileType" and get_augroups(cur) or nil,
            buffer = buf,
            data = cur_data,
        })
        cur_data = nil
        cur = EVENT_TRIGGERS[cur]
    end
    return state
end

local function replay_event_state(state)
    for _, item in ipairs(state) do
        local exec_opts = {
            modeline = false,
            data = item.data,
        }
        if item.buffer and item.buffer > 0 and vim.api.nvim_buf_is_valid(item.buffer) then
            exec_opts.buffer = item.buffer
        end
        if item.exclude == nil then
            pcall(vim.api.nvim_exec_autocmds, item.event, exec_opts)
        else
            local seen = {}
            for _, autocmd in ipairs(vim.api.nvim_get_autocmds({ event = item.event })) do
                local group = autocmd.group_name
                if group and not seen[group] and not item.exclude[group] then
                    seen[group] = true
                    local opts = vim.tbl_extend("force", exec_opts, { group = group })
                    pcall(vim.api.nvim_exec_autocmds, item.event, opts)
                end
            end
        end
    end
end

local function normalize_spec(raw, is_dep)
    if type(raw) == "string" then
        local src = expand_src(raw)
        if not src then
            return raw
        end
        raw = { src = src }
    end

    if type(raw) ~= "table" or not is_enabled(raw) then
        return nil
    end

    local src = expand_src(raw.src or raw[1])
    local virtual = raw.virtual == true or src == nil
    local name = raw.name
    if not name then
        if virtual then
            virtual_id = virtual_id + 1
            name = "__virtual_" .. virtual_id
        else
            name = repo_name(src)
        end
    end

    local deps = {}
    for _, dep in ipairs(raw.dependencies or {}) do
        local dep_name = normalize_spec(dep, true)
        if dep_name then
            table.insert(deps, dep_name)
        end
    end

    local has_trigger = raw.event ~= nil
        or raw.ft ~= nil
        or raw.cmd ~= nil
        or raw.keys ~= nil

    local existing = plugins[name]
    if existing then
        existing.src = existing.src or src
        existing.version = existing.version or raw.version
        if not virtual then
            existing.virtual = false
        end
        for _, dep_name in ipairs(deps) do
            if not vim.tbl_contains(existing.deps, dep_name) then
                table.insert(existing.deps, dep_name)
            end
        end
        if not is_dep then
            existing.dep_only = false
            existing.main = raw.main or existing.main
            existing.priority = raw.priority or existing.priority
            existing.init = raw.init or existing.init
            existing.opts = raw.opts ~= nil and raw.opts or existing.opts
            existing.config = raw.config ~= nil and raw.config or existing.config
            existing.event = raw.event or existing.event
            existing.ft = raw.ft or existing.ft
            existing.cmd = raw.cmd or existing.cmd
            existing.keys = raw.keys or existing.keys
            if raw.lazy ~= nil then
                existing.lazy = raw.lazy
            elseif not has_trigger then
                existing.lazy = false
            end
        end
        return name
    end

    local is_lazy
    if raw.lazy ~= nil then
        is_lazy = raw.lazy
    elseif is_dep then
        is_lazy = true
    else
        is_lazy = has_trigger
    end

    plugins[name] = {
        name = name,
        src = src,
        version = raw.version,
        virtual = virtual,
        dep_only = is_dep == true,
        lazy = is_lazy,
        priority = raw.priority or DEFAULT_PRIORITY,
        main = raw.main,
        init = raw.init,
        opts = raw.opts,
        config = raw.config,
        event = raw.event,
        ft = raw.ft,
        cmd = raw.cmd,
        keys = raw.keys,
        deps = deps,
    }
    table.insert(order, name)
    return name
end

local function collect_spec(raw)
    if type(raw) ~= "table" then
        return
    end
    if #raw > 0 and type(raw[1]) == "table" then
        for _, item in ipairs(raw) do
            collect_spec(item)
        end
        return
    end
    if next(raw) == nil then
        return
    end
    normalize_spec(raw, false)
end

local function load_dir(dir)
    local root = vim.fn.stdpath("config") .. "/lua/" .. dir
    if not vim.uv.fs_stat(root) then
        return
    end

    local modules = {}
    for entry, kind in vim.fs.dir(root) do
        local path = root .. "/" .. entry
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

    for _, mod in ipairs(modules) do
        local full = dir .. "." .. mod
        local ok, res = pcall(require, full)
        if not ok then
            vim.notify(
                "Failed to load plugin spec: " .. full .. "\n" .. res,
                vim.log.levels.ERROR
            )
        else
            collect_spec(res)
        end
    end
end

function M.load(name)
    local plugin = plugins[name]
    if not plugin or loaded[name] or loading[name] then
        return
    end

    loading[name] = true
    run_cleanups(name)

    for _, dep in ipairs(plugin.deps) do
        M.load(dep)
    end

    if not plugin.virtual then
        vim.cmd.packadd(plugin.name)
    end

    loaded[name] = true
    loading[name] = nil

    local opts = plugin.opts
    if type(opts) == "function" then
        opts = opts(plugin)
    end

    if type(plugin.config) == "function" then
        local ok, err = pcall(plugin.config, plugin, opts)
        if not ok then
            vim.notify(
                "Failed to run config for " .. name .. "\n" .. err,
                vim.log.levels.ERROR
            )
        end
    elseif plugin.config == true or (plugin.config == nil and opts ~= nil) then
        local main = infer_main(plugin)
        local ok, err = pcall(function()
            require(main).setup(opts or {})
        end)
        if not ok then
            vim.notify(
                "Failed to setup " .. name .. " (" .. main .. ")\n" .. err,
                vim.log.levels.ERROR
            )
        end
    end

    install_keys(plugin)
end

local function parse_event(spec)
    if spec == "VeryLazy" then
        return { event = "User", pattern = "VeryLazy" }
    end
    if type(spec) == "string" then
        local ev, pat = spec:match("^(%w+)%s+(.*)$")
        return { event = ev or spec, pattern = pat }
    end
    return spec
end

local function register_event(plugin, spec)
    local parsed = parse_event(spec)
    local done = false
    local id = vim.api.nvim_create_autocmd(parsed.event, {
        pattern = parsed.pattern,
        once = true,
        callback = function(ev)
            if done or loaded[plugin.name] then
                return
            end
            done = true
            local state = ev.event ~= "User"
                and capture_event_state(ev.event, ev.buf, ev.data)
                or nil
            M.load(plugin.name)
            if state then
                replay_event_state(state)
            end
        end,
    })
    add_cleanup(plugin.name, function()
        done = true
        pcall(vim.api.nvim_del_autocmd, id)
    end)
end

local function register_cmd(plugin, cmd)
    vim.api.nvim_create_user_command(cmd, function(ev)
        local command = {
            cmd = cmd,
            bang = ev.bang or nil,
            mods = ev.smods,
            args = ev.fargs,
            count = ev.count >= 0 and ev.range == 0 and ev.count or nil,
        }
        if ev.range == 1 then
            command.range = { ev.line1 }
        elseif ev.range == 2 then
            command.range = { ev.line1, ev.line2 }
        end

        M.load(plugin.name)

        local info = vim.api.nvim_get_commands({})[cmd]
            or vim.api.nvim_buf_get_commands(0, {})[cmd]
        if not info then
            vim.schedule(function()
                vim.notify(
                    "Command `" .. cmd .. "` not found after loading " .. plugin.name,
                    vim.log.levels.ERROR
                )
            end)
            return
        end

        command.nargs = info.nargs
        if ev.args and ev.args ~= "" and info.nargs and info.nargs:find("[1?]") then
            command.args = { ev.args }
        end
        vim.cmd(command)
    end, {
        bang = true,
        range = true,
        nargs = "*",
        complete = function(_, line)
            M.load(plugin.name)
            return vim.fn.getcompletion(line, "cmdline")
        end,
    })
    add_cleanup(plugin.name, function()
        pcall(vim.api.nvim_del_user_command, cmd)
    end)
end

local function register_key(plugin, entry)
    local key = parse_key(entry)
    if key.rhs == false then
        return
    end

    local function attach(buf)
        for _, mode in ipairs(key.modes) do
            vim.keymap.set(mode, key.lhs, function()
                M.load(plugin.name)
                local lhs = mode:sub(-1) == "a" and (key.lhs .. "<C-]>") or key.lhs
                local feed = vim.api.nvim_replace_termcodes("<Ignore>" .. lhs, true, true, true)
                vim.api.nvim_feedkeys(feed, "i", false)
            end, {
                desc = key.opts.desc,
                nowait = key.opts.nowait,
                expr = true,
                buffer = buf,
            })
            add_cleanup(plugin.name, function()
                pcall(vim.keymap.del, mode, key.lhs, { buffer = buf })
            end)
        end
    end

    if key.ft then
        local fts = to_list(key.ft)
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.api.nvim_buf_is_loaded(buf)
                and vim.tbl_contains(fts, vim.bo[buf].filetype)
            then
                attach(buf)
            end
        end
        local id = vim.api.nvim_create_autocmd("FileType", {
            pattern = fts,
            callback = function(ev)
                if not loaded[plugin.name] then
                    attach(ev.buf)
                end
            end,
        })
        add_cleanup(plugin.name, function()
            pcall(vim.api.nvim_del_autocmd, id)
        end)
    else
        attach()
    end
end

local function register_handlers(plugin)
    for _, ev in ipairs(to_list(plugin.event)) do
        register_event(plugin, ev)
    end
    for _, ft in ipairs(to_list(plugin.ft)) do
        source_ftdetect(plugin.path)
        register_event(plugin, { event = "FileType", pattern = ft })
    end
    for _, cmd in ipairs(to_list(plugin.cmd)) do
        register_cmd(plugin, cmd)
    end
    for _, key in ipairs(plugin.keys or {}) do
        register_key(plugin, key)
    end
end

local function install_module_loader()
    if loader_installed then
        return
    end
    loader_installed = true

    table.insert(package.loaders, function(modname)
        local top = modname:match("^[^./]+") or modname
        for _, name in ipairs(order) do
            local plugin = plugins[name]
            if not plugin.virtual
                and not loaded[name]
                and not loading[name]
                and plugin.path
                and scan_topmods(plugin.path)[top]
            then
                M.load(name)
                local mod = package.loaded[modname]
                if mod ~= nil then
                    return function()
                        return mod
                    end
                end
                local rel = modname:gsub("%.", "/")
                local candidates = {
                    plugin.path .. "/lua/" .. rel .. ".lua",
                    plugin.path .. "/lua/" .. rel .. "/init.lua",
                }
                for _, file in ipairs(candidates) do
                    if vim.uv.fs_stat(file) then
                        return assert(loadfile(file))
                    end
                end
            end
        end
    end)
end

local function setup_very_lazy()
    local function fire()
        vim.schedule(function()
            if vim.v.exiting ~= vim.NIL then
                return
            end
            vim.api.nvim_exec_autocmds("User", {
                pattern = "VeryLazy",
                modeline = false,
            })
        end)
    end

    if vim.v.vim_did_enter == 1 then
        fire()
    else
        vim.api.nvim_create_autocmd("UIEnter", {
            once = true,
            callback = fire,
        })
    end
end

function M.setup(dirs)
    local list = type(dirs) == "table" and dirs or { dirs }
    for _, dir in ipairs(list) do
        load_dir(dir)
    end

    local pack_specs = {}
    for _, name in ipairs(order) do
        local plugin = plugins[name]
        if not plugin.virtual then
            table.insert(pack_specs, {
                src = plugin.src,
                name = plugin.name,
                version = plugin.version,
            })
        end
    end

    if #pack_specs > 0 then
        vim.pack.add(pack_specs, {
            confirm = CONFIRM,
            load = function(plug)
                local plugin = plugins[plug.spec.name]
                if plugin then
                    plugin.path = plug.path
                end
            end,
        })
    end

    install_module_loader()

    for _, name in ipairs(order) do
        local plugin = plugins[name]
        if plugin.init then
            local ok, err = pcall(plugin.init, plugin)
            if not ok then
                vim.notify(
                    "Failed to run init for " .. name .. "\n" .. err,
                    vim.log.levels.ERROR
                )
            end
        end
    end

    local eager = {}
    for _, name in ipairs(order) do
        local plugin = plugins[name]
        if not plugin.lazy then
            table.insert(eager, plugin)
        end
    end
    table.sort(eager, function(a, b)
        if a.priority ~= b.priority then
            return a.priority > b.priority
        end
        return a.name < b.name
    end)

    for _, plugin in ipairs(eager) do
        M.load(plugin.name)
    end

    for _, name in ipairs(order) do
        local plugin = plugins[name]
        if plugin.lazy and not loaded[name] then
            register_handlers(plugin)
        end
    end

    setup_very_lazy()
end

return M
