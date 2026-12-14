local pick = require("mini.pick")
local preview = require("plugins.pick-preview")
local uv = vim.uv or vim.loop

local default_items = {
    "conform",
    "nvim-treesitter",
    "vim.lsp",
}

local exclude = {
    "lspconfig",
}

local DEBOUNCE_MS = 120

local function is_health_module(name)
    if name == "vim.health" then
        return false
    end
    return name:match("%.health$") ~= nil or name:match("%.health%.") ~= nil
end

local function is_item_health_module(name, item)
    if name == "vim.health" then
        return false
    end
    if name == item .. ".health" then
        return true
    end
    local prefix = "^" .. vim.pesc(item) .. "%."
    return name:match(prefix) ~= nil and is_health_module(name)
end

local function append_lines(lines, prefix, text)
    local content = text == nil and "" or tostring(text)
    local split = vim.split(content, "\r?\n", { plain = false })
    for i, line in ipairs(split) do
        table.insert(lines, (i == 1 and prefix or string.rep(" ", #prefix)) .. line)
    end
end

local function append_advice(lines, ...)
    local n = select("#", ...)
    if n == 0 then
        return
    end

    local advice_lines = {}
    for i = 1, n do
        local advice = select(i, ...)
        if type(advice) == "table" then
            for _, item in ipairs(advice) do
                if item ~= nil then
                    append_lines(advice_lines, "    - ", item)
                end
            end
        elseif advice ~= nil then
            append_lines(advice_lines, "    - ", advice)
        end
    end

    if #advice_lines > 0 then
        table.insert(lines, "  - ADVICE:")
        vim.list_extend(lines, advice_lines)
    end
end

local function run_health_api(item)
    if item == "vim" or item == "vim.health" then
        return {
            item,
            "",
            "Core healthcheck runner.",
            "Press <Enter> to run :checkhealth " .. item,
        }
    end

    local mod_name = item .. ".health"
    local lines = {}

    local orig = {
        start = vim.health.start,
        ok = vim.health.ok,
        warn = vim.health.warn,
        error = vim.health.error,
        info = vim.health.info,
    }

    local function on_start(name)
        name = tostring(name or "")
        if #lines > 0 then
            table.insert(lines, "")
        end
        table.insert(lines, name)
        table.insert(lines, string.rep("=", math.max(1, vim.fn.strdisplaywidth(name))))
    end

    local function on_ok(msg)
        append_lines(lines, "- OK ", msg)
    end

    local function on_info(msg)
        append_lines(lines, "- ", msg)
    end

    local function on_warn(msg, ...)
        append_lines(lines, "- WARNING ", msg)
        append_advice(lines, ...)
    end

    local function on_error(msg, ...)
        append_lines(lines, "- ERROR ", msg)
        append_advice(lines, ...)
    end

    vim.health.start = on_start
    vim.health.ok = on_ok
    vim.health.info = on_info
    vim.health.warn = on_warn
    vim.health.error = on_error

    local legacy_hooks = {
        report_start = on_start,
        report_ok = on_ok,
        report_info = on_info,
        report_warn = on_warn,
        report_error = on_error,
    }
    for k, fn in pairs(legacy_hooks) do
        local orig_fn = rawget(vim.health, k)
        if orig_fn ~= nil then
            orig[k] = orig_fn
            vim.health[k] = fn
        end
    end

    local loaded_before = {}
    for k in pairs(package.loaded) do
        if is_item_health_module(k, item) then
            package.loaded[k] = nil
        else
            loaded_before[k] = true
        end
    end

    local ok_mod, mod = pcall(require, mod_name)
    local is_lua_health = ok_mod
        and type(mod) == "table"
        and type(mod.check) == "function"

    if is_lua_health then
        local ok_run, err = pcall(mod.check)
        if not ok_run then
            append_lines(lines, "- ERROR ", "Healthcheck failed: " .. tostring(err))
        end
    end

    for k, fn in pairs(orig) do
        vim.health[k] = fn
    end

    for k in pairs(package.loaded) do
        if
            is_item_health_module(k, item)
            or (not loaded_before[k] and is_health_module(k))
        then
            package.loaded[k] = nil
        end
    end

    if not is_lua_health then
        return {
            item,
            "",
            "Legacy Vimscript or non-standard healthcheck.",
            "Press <Enter> to run :checkhealth " .. item,
        }
    end

    return #lines > 0 and lines or { "(No output from " .. mod_name .. ".check())" }
end

local function get_health_items()
    local excluded = {}
    for _, name in ipairs(exclude) do
        excluded[name] = true
    end

    local items = {}
    for _, item in ipairs(vim.fn.getcompletion("", "checkhealth")) do
        if not excluded[item] then
            table.insert(items, item)
        end
    end
    return items
end

local function render_lines(buf_id, lines)
    if not vim.api.nvim_buf_is_valid(buf_id) then
        return
    end
    vim.bo[buf_id].modifiable = true
    vim.api.nvim_buf_set_lines(buf_id, 0, -1, false, lines)
    if vim.bo[buf_id].syntax ~= "checkhealth" then
        vim.bo[buf_id].syntax = "checkhealth"
    end
    vim.bo[buf_id].modifiable = false
end

local function pick_health(items, name, preview_only)
    local cache = {}
    local timer = nil
    local latest_item = nil
    local stop_au = nil

    local function stop_timer()
        if timer and not timer:is_closing() then
            timer:stop()
            timer:close()
        end
        timer = nil
    end

    local function ensure_timer()
        if not timer or timer:is_closing() then
            timer = uv.new_timer()
        end
        if not stop_au then
            stop_au = vim.api.nvim_create_autocmd("User", {
                pattern = "MiniPickStop",
                once = true,
                callback = function()
                    stop_au = nil
                    stop_timer()
                end,
            })
        end
        return timer
    end

    local start = preview_only and preview.start_preview or pick.start
    local ok, err = pcall(start, {
        source = {
            name = name or "Checkhealth",
            items = items,
            preview = function(buf_id, item)
                if
                    type(item) ~= "string"
                    or item == ""
                    or not vim.api.nvim_buf_is_valid(buf_id)
                then
                    return
                end

                latest_item = item
                if timer and not timer:is_closing() then
                    timer:stop()
                end

                if cache[item] then
                    render_lines(buf_id, cache[item])
                    return
                end

                render_lines(buf_id, { "Running healthcheck for " .. item .. "..." })

                local active_timer = ensure_timer()
                if not active_timer or active_timer:is_closing() then
                    return
                end

                active_timer:start(
                    DEBOUNCE_MS,
                    0,
                    vim.schedule_wrap(function()
                        if
                            latest_item ~= item
                            or not vim.api.nvim_buf_is_valid(buf_id)
                        then
                            return
                        end
                        local lines = run_health_api(item)
                        cache[item] = lines
                        if
                            latest_item == item
                            and vim.api.nvim_buf_is_valid(buf_id)
                        then
                            render_lines(buf_id, lines)
                            vim.cmd("redraw")
                        end
                    end)
                )
            end,
            choose = function(item)
                stop_timer()
                if type(item) == "string" and item ~= "" then
                    vim.schedule(function()
                        vim.cmd({ cmd = "checkhealth", args = { item } })
                    end)
                end
            end,
        },
    })

    stop_timer()
    if stop_au then
        pcall(vim.api.nvim_del_autocmd, stop_au)
        stop_au = nil
    end
    if not ok then
        error(err)
    end
end

vim.keymap.set("n", "<leader>ch", function()
    pick_health(default_items, "Checkhealth", true)
end, { desc = "Pick checkhealth (default)" })

vim.keymap.set("n", "<leader>cH", function()
    pick_health(get_health_items(), "Checkhealth (All)")
end, { desc = "Pick checkhealth (all)" })
