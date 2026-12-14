local M = {}

local OIL_WINBAR = "%!v:lua.require'oil.dired'.winbar()"
local ls_ns = vim.api.nvim_create_namespace("oil_ls_virt")
local buf_state = {}
local is_setup = false

local function set_winbar_hl()
    local wb = vim.api.nvim_get_hl(0, { name = "WinBar", link = false })
    vim.api.nvim_set_hl(0, "OilWinBar", {
        fg = wb.fg,
        bg = "NONE",
        bold = wb.bold,
    })
end

local function format_available(dir)
    local stat = vim.uv.fs_statfs(dir)
    if not stat or not stat.bavail or not stat.bsize then
        return ""
    end

    local bytes = stat.bavail * stat.bsize
    local units = { "B", "KiB", "MiB", "GiB", "TiB" }
    local idx = 1
    while bytes >= 1024 and idx < #units do
        bytes = bytes / 1024
        idx = idx + 1
    end

    return string.format(" (%d %s available)", math.floor(bytes), units[idx])
end

local function format_size(size)
    if size >= 1e9 then
        return string.format("%.1fG", size / 1e9)
    elseif size >= 1e6 then
        return string.format("%.1fM", size / 1e6)
    elseif size >= 1e3 then
        return string.format("%.1fk", size / 1e3)
    end
    return string.format("%d", size)
end

local function format_mtime(sec, current_year)
    if vim.fn.strftime("%Y", sec) ~= current_year then
        return vim.fn.strftime("%b %d  %Y", sec)
    end
    return vim.fn.strftime("%b %d %H:%M", sec)
end

local function restore_non_oil_win_options(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if require("oil.util").is_oil_bufnr(bufnr) then
        return
    end

    local winid = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_buf(winid) ~= bufnr then
        return
    end

    if vim.wo[winid].winbar == OIL_WINBAR then
        vim.wo[winid].winbar = ""
    end

    if vim.wo[winid].signcolumn == "yes:2" then
        vim.wo[winid].signcolumn = vim.go.signcolumn
    end

    local winhl = vim.wo[winid].winhighlight
    if winhl:find("OilWinBar", 1, true) then
        local cleaned = winhl
            :gsub(",?WinBar:OilWinBar", "")
            :gsub(",?WinBarNC:OilWinBar", "")
            :gsub("^,", "")
        vim.wo[winid].winhighlight = cleaned
    end
end

local function sync_ls_virt_text(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if vim.bo[bufnr].filetype ~= "oil" or vim.b[bufnr].oil_rendering then
        return
    end

    local state = buf_state[bufnr]
    if not state then
        return
    end

    vim.api.nvim_buf_clear_namespace(bufnr, ls_ns, 0, -1)

    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local blank_prefix = state.prefix_width > 0
        and string.rep(" ", state.prefix_width)
        or nil

    for lnum, line in ipairs(lines) do
        local id_prefix = line:match("^(/%d+ )")
        if id_prefix then
            local id = tonumber(id_prefix:sub(2, -2))
            local text = id and state.by_id[id] or blank_prefix
            if text then
                vim.api.nvim_buf_set_extmark(bufnr, ls_ns, lnum - 1, #id_prefix, {
                    virt_text = { { text, "Comment" } },
                    virt_text_pos = "inline",
                    right_gravity = false,
                })
            end
        elseif blank_prefix then
            vim.api.nvim_buf_set_extmark(bufnr, ls_ns, lnum - 1, 0, {
                virt_text = { { blank_prefix, "Comment" } },
                virt_text_pos = "inline",
                right_gravity = false,
            })
        end
    end
end

local function render_ls_virt_text(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end
    if vim.bo[bufnr].filetype ~= "oil" or vim.b[bufnr].oil_rendering then
        return
    end

    local oil = require("oil")
    local dir = oil.get_current_dir(bufnr)
    if not dir then
        buf_state[bufnr] = nil
        vim.api.nvim_buf_clear_namespace(bufnr, ls_ns, 0, -1)
        return
    end

    local perms_mod = require("oil.adapters.files.permissions")
    local current_year = vim.fn.strftime("%Y")
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    local rows = {}
    local max_size = 1

    for lnum, line in ipairs(lines) do
        if line:match("^/%d+ ") then
            local entry = oil.get_entry_on_line(bufnr, lnum)
            if entry and entry.id and entry.id ~= 0 and entry.name then
                local stat = vim.uv.fs_lstat(dir .. entry.name)
                if stat then
                    local type_char = stat.type == "directory" and "d"
                        or (stat.type == "link" and "l" or "-")
                    local size = format_size(stat.size or 0)
                    max_size = math.max(max_size, #size)
                    table.insert(rows, {
                        id = entry.id,
                        perms = type_char .. perms_mod.mode_to_str(stat.mode),
                        size = size,
                        mtime = format_mtime(stat.mtime and stat.mtime.sec or 0, current_year),
                    })
                end
            end
        end
    end

    local by_id = {}
    local prefix_width = 0
    for _, row in ipairs(rows) do
        local text = string.format(
            "%s %" .. max_size .. "s %s ",
            row.perms,
            row.size,
            row.mtime
        )
        by_id[row.id] = text
        if prefix_width == 0 then
            prefix_width = vim.api.nvim_strwidth(text)
        end
    end

    buf_state[bufnr] = {
        by_id = by_id,
        prefix_width = prefix_width,
    }
    sync_ls_virt_text(bufnr)
end

function M.winbar()
    local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
    if vim.bo[bufnr].filetype ~= "oil" then
        return ""
    end

    local dir = require("oil").get_current_dir(bufnr)
    if dir then
        local path = dir == "/" and "/" or dir:gsub("/$", "")
        return (" " .. path .. ":" .. format_available(dir)):gsub("%%", "%%%%")
    end
    return (" " .. vim.api.nvim_buf_get_name(bufnr)):gsub("%%", "%%%%")
end

function M.setup()
    if is_setup then
        return
    end
    is_setup = true

    set_winbar_hl()

    local group = vim.api.nvim_create_augroup("oil_dired", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        callback = set_winbar_hl,
    })
    vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
        group = group,
        callback = function(args)
            restore_non_oil_win_options(args.buf)
        end,
    })
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "InsertEnter" }, {
        group = group,
        callback = function(args)
            sync_ls_virt_text(args.buf)
        end,
    })
    vim.api.nvim_create_autocmd("BufUnload", {
        group = group,
        callback = function(args)
            buf_state[args.buf] = nil
        end,
    })

    local oil_util = require("oil.util")
    local orig_set_highlights = oil_util.set_highlights
    rawset(oil_util, "set_highlights", function(bufnr, highlights)
        orig_set_highlights(bufnr, highlights)
        render_ls_virt_text(bufnr)
    end)
end

return M
