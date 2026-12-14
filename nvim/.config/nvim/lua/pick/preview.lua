local pick = require("mini.pick")

local M = {}

M.TOGGLE_PREVIEW_KEY = "<F13>"

local TOGGLE_PREVIEW_CODE = vim.keycode(M.TOGGLE_PREVIEW_KEY)

local SCALE = {
    normal = { width = 0.65, height = 0.45 },
    preview = { width = 0.85, height = 0.75 },
}

local KEY = {
    move_down = vim.keycode("<C-j>"),
    move_up = vim.keycode("<C-k>"),
    scroll_down = vim.keycode("<C-d>"),
    scroll_up = vim.keycode("<C-u>"),
    scroll_left = vim.keycode("<C-h>"),
    scroll_right = vim.keycode("<C-l>"),
    toggle_preview = vim.keycode("<C-p>"),
    move_start = vim.keycode("<C-g>"),
    down = vim.keycode("<Down>"),
    up = vim.keycode("<Up>"),
    home = vim.keycode("<Home>"),
    cr = vim.keycode("<CR>"),
    esc = vim.keycode("<Esc>"),
    ctrl_c = vim.keycode("<C-c>"),
}

local PREVIEW_KEYMAP = {
    j = KEY.move_down,
    k = KEY.move_up,
    d = KEY.scroll_down,
    u = KEY.scroll_up,
    h = KEY.scroll_left,
    l = KEY.scroll_right,
    p = KEY.toggle_preview,
}

local LOCKED_KEYMAP = {
    j = KEY.move_down,
    k = KEY.move_up,
    d = KEY.scroll_down,
    u = KEY.scroll_up,
    h = KEY.scroll_left,
    l = KEY.scroll_right,
    g = KEY.move_start,
    q = KEY.esc,
    [KEY.move_down] = KEY.move_down,
    [KEY.move_up] = KEY.move_up,
    [KEY.scroll_down] = KEY.scroll_down,
    [KEY.scroll_up] = KEY.scroll_up,
    [KEY.scroll_left] = KEY.scroll_left,
    [KEY.scroll_right] = KEY.scroll_right,
    [KEY.move_start] = KEY.move_start,
    [KEY.down] = KEY.move_down,
    [KEY.up] = KEY.move_up,
    [KEY.home] = KEY.move_start,
    [KEY.cr] = KEY.cr,
    [KEY.esc] = KEY.esc,
    [KEY.ctrl_c] = KEY.ctrl_c,
}

local is_setup = false
local in_preview = false
local lock_next_picker = false
local locked_preview = false
local pending_toggle_preview = false
local toggle_preview_fed = false
local in_real_getcharstr = false
local passthrough_next = false
local orig_getcharstr = nil

local function centered_window(scale)
    local has_tabline = vim.o.showtabline == 2
        or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
    local has_statusline = vim.o.laststatus > 0
    local top_offset = has_tabline and 1 or 0
    local max_height = vim.o.lines
        - vim.o.cmdheight
        - top_offset
        - (has_statusline and 1 or 0)
    local max_width = vim.o.columns
    local height = math.max(
        1,
        math.min(math.floor(max_height * scale.height), max_height - 2)
    )
    local width = math.max(
        1,
        math.min(math.floor(max_width * scale.width), max_width - 2)
    )
    return {
        relative = "editor",
        anchor = "NW",
        border = "rounded",
        height = height,
        width = width,
        row = top_offset + math.max(0, math.floor((max_height - height - 2) / 2)),
        col = math.max(0, math.floor((max_width - width - 2) / 2)),
    }
end

local function get_main_win()
    local state = pick.get_picker_state()
    if not state or not state.windows then
        return nil
    end
    local win = state.windows.main
    if not win or not vim.api.nvim_win_is_valid(win) then
        return nil
    end
    return win
end

local function get_paste_code()
    local opts = pick.get_picker_opts()
    local paste = opts and opts.mappings and opts.mappings.paste
    if type(paste) ~= "string" or paste == "" then
        return nil
    end
    return vim.keycode(paste)
end

function M.window_config()
    local use_preview = in_preview or locked_preview or lock_next_picker
    return centered_window(use_preview and SCALE.preview or SCALE.normal)
end

local function apply_window_size()
    if not pick.is_picker_active() then
        return
    end
    local win = get_main_win()
    if win then
        vim.api.nvim_win_set_config(win, M.window_config())
    end
end

local function refresh_window()
    if not pick.is_picker_active() then
        return
    end
    pick.refresh()
end

local function sync_window_size()
    if locked_preview or pending_toggle_preview or not pick.is_picker_active() then
        return
    end
    local state = pick.get_picker_state()
    if not state or not state.windows or not state.buffers then
        return
    end
    local win = state.windows.main
    if not win or not vim.api.nvim_win_is_valid(win) then
        return
    end

    local buf = vim.api.nvim_win_get_buf(win)
    local is_preview = buf ~= state.buffers.main and buf ~= state.buffers.info
    if in_preview ~= is_preview then
        in_preview = is_preview
        apply_window_size()
        if not in_preview then
            vim.schedule(refresh_window)
        end
    end
end

local function is_printable(char)
    local b1 = string.byte(char, 1)
    if not b1 or b1 == 0x80 then
        return false
    end
    return vim.fn.strchars(char) == 1 and b1 >= 32 and b1 ~= 127
end

local function set_getcharstr(fn)
    rawset(vim.fn, "getcharstr", fn)
end

local function restore_preview_keys()
    if orig_getcharstr then
        set_getcharstr(orig_getcharstr)
        orig_getcharstr = nil
    end
    in_real_getcharstr = false
    passthrough_next = false
end

local function reset_state()
    in_preview = false
    lock_next_picker = false
    locked_preview = false
    pending_toggle_preview = false
    toggle_preview_fed = false
    in_real_getcharstr = false
    passthrough_next = false
end

local function has_current_match()
    local matches = pick.get_picker_matches()
    return matches ~= nil and matches.current ~= nil
end

local function feed_locked_preview_toggle()
    if
        not locked_preview
        or not pending_toggle_preview
        or toggle_preview_fed
        or not in_real_getcharstr
    then
        return
    end
    if not has_current_match() then
        return
    end
    toggle_preview_fed = true
    vim.api.nvim_feedkeys(TOGGLE_PREVIEW_CODE, "int", false)
end

local function install_preview_keys()
    if orig_getcharstr then
        return
    end
    local real_getcharstr = vim.fn.getcharstr
    orig_getcharstr = real_getcharstr

    set_getcharstr(function(...)
        if not pick.is_picker_active() then
            restore_preview_keys()
            return real_getcharstr(...)
        end

        local expr = select(1, ...)
        if expr == 0 or expr == 1 then
            return real_getcharstr(...)
        end

        if passthrough_next then
            passthrough_next = false
            in_real_getcharstr = true
            local ok, char = pcall(real_getcharstr, ...)
            in_real_getcharstr = false
            if not ok then
                error(char, 0)
            end
            return char
        end

        if pending_toggle_preview then
            if not locked_preview then
                pending_toggle_preview = false
                return TOGGLE_PREVIEW_CODE
            end
            if has_current_match() then
                pending_toggle_preview = false
                toggle_preview_fed = false
                return TOGGLE_PREVIEW_CODE
            end
        end

        sync_window_size()

        while true do
            in_real_getcharstr = true
            local ok, char = pcall(real_getcharstr, ...)
            in_real_getcharstr = false
            if not ok then
                error(char, 0)
            end

            if type(char) ~= "string" or char == "" then
                return char
            end

            if pending_toggle_preview and char == TOGGLE_PREVIEW_CODE then
                pending_toggle_preview = false
                toggle_preview_fed = false
                return TOGGLE_PREVIEW_CODE
            end

            if locked_preview then
                local allowed = LOCKED_KEYMAP[char]
                if allowed then
                    return allowed
                end
            elseif in_preview then
                local mapped = PREVIEW_KEYMAP[char]
                if mapped then
                    return mapped
                end
                if char == get_paste_code() then
                    passthrough_next = true
                    return char
                end
                if not is_printable(char) then
                    return char
                end
            else
                return char
            end
        end
    end)
end

function M.toggle()
    if locked_preview then
        return
    end
    if not in_preview and not has_current_match() then
        return
    end

    in_preview = not in_preview
    apply_window_size()

    if orig_getcharstr then
        pending_toggle_preview = true
    else
        vim.api.nvim_feedkeys(TOGGLE_PREVIEW_CODE, "int", false)
    end

    if not in_preview then
        vim.schedule(refresh_window)
    end
    vim.schedule(sync_window_size)
end

function M.start_preview(opts)
    if not is_setup then
        M.setup()
    end

    if pick.is_picker_active() then
        vim.api.nvim_create_autocmd("User", {
            pattern = "MiniPickStop",
            once = true,
            callback = vim.schedule_wrap(function()
                M.start_preview(opts)
            end),
        })
        pick.stop()
        return
    end

    if vim.fn.getcmdwintype() ~= "" then
        return pick.start(opts)
    end

    lock_next_picker = true
    locked_preview = true
    in_preview = true
    pending_toggle_preview = true
    toggle_preview_fed = false
    passthrough_next = false
    install_preview_keys()

    local ok, res = pcall(pick.start, opts)
    reset_state()
    restore_preview_keys()
    if not ok then
        error(res)
    end
    return res
end

function M.setup()
    is_setup = true
    local group = vim.api.nvim_create_augroup("mini_pick_preview", { clear = true })

    vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "MiniPickStart",
        callback = function()
            if lock_next_picker then
                lock_next_picker = false
                locked_preview = true
                in_preview = true
            else
                locked_preview = false
                in_preview = false
                pending_toggle_preview = false
                toggle_preview_fed = false
                passthrough_next = false
            end

            install_preview_keys()
        end,
    })

    vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "MiniPickStop",
        callback = function()
            reset_state()
            restore_preview_keys()
        end,
    })

    vim.api.nvim_create_autocmd("BufWinEnter", {
        group = group,
        callback = sync_window_size,
    })

    vim.api.nvim_create_autocmd("User", {
        group = group,
        pattern = "MiniPickMatch",
        callback = function()
            feed_locked_preview_toggle()
            sync_window_size()
        end,
    })
end

return M
