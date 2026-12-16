local M = {}

local OIL_WINBAR = "%!v:lua.require'extensions.oil.dired'.winbar()"
local ls_ns = vim.api.nvim_create_namespace("oil_ls_virt")
local buf_state = {}
local stat_cache = {}
local avail_cache = {}
local pending_render = {}
local is_setup = false

local PERM_HIGHLIGHTS = {
  r = "OilDiredRead",
  w = "OilDiredWrite",
  x = "OilDiredExec",
  s = "OilDiredExec",
  t = "OilDiredExec",
  S = "OilDiredRead",
  T = "OilDiredRead",
}

local function is_local_oil_buf(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return false
  end
  if vim.bo[bufnr].filetype ~= "oil" then
    return false
  end
  local name = vim.api.nvim_buf_get_name(bufnr)
  return vim.startswith(name, "oil://")
end

local function set_highlights()
  local wb = vim.api.nvim_get_hl(0, { name = "WinBar", link = false })
  vim.api.nvim_set_hl(0, "OilWinBar", {
    fg = wb.fg,
    bg = "NONE",
    bold = wb.bold,
  })

  local links = {
    OilDiredDir = "Directory",
    OilDiredLink = "Special",
    OilDiredDash = "Comment",
    OilDiredRead = "DiagnosticWarn",
    OilDiredWrite = "DiagnosticError",
    OilDiredExec = "DiagnosticOk",
    OilDiredSize = "Number",
    OilDiredSizeUnit = "DiagnosticWarn",
    OilDiredTime = "DiagnosticInfo",
    OilDiredExecFile = "DiagnosticOk",
  }
  for group, target in pairs(links) do
    vim.api.nvim_set_hl(0, group, { default = true, link = target })
  end
end

local function get_lstat(bufnr, dir, name)
  local cache = stat_cache[bufnr]
  if not cache then
    cache = {}
    stat_cache[bufnr] = cache
  end

  local stat = cache[name]
  if stat == nil then
    local full_path = vim.fs.joinpath(dir, name)
    stat = vim.uv.fs_lstat(full_path) or false
    cache[name] = stat
  end
  return stat ~= false and stat or nil
end

local function compute_available(dir)
  local ok, stat = pcall(vim.uv.fs_statfs, dir)
  if not ok or not stat or not stat.bavail or not stat.bsize then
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

local function get_available(bufnr, dir)
  local cached = avail_cache[bufnr]
  if cached and cached.dir == dir then
    return cached.text
  end
  local text = compute_available(dir)
  avail_cache[bufnr] = { dir = dir, text = text }
  return text
end

local function format_size_parts(stat)
  if stat.type == "directory" then
    return "-", ""
  end

  local size = stat.size or 0
  if size >= 1e9 then
    return string.format("%.1f", size / 1e9), "G"
  elseif size >= 1e6 then
    return string.format("%.1f", size / 1e6), "M"
  elseif size >= 1e3 then
    return string.format("%.1f", size / 1e3), "k"
  end
  return string.format("%d", size), ""
end

local function format_mtime(sec, current_year)
  if vim.fn.strftime("%Y", sec) ~= current_year then
    return vim.fn.strftime("%b %d  %Y", sec)
  end
  return vim.fn.strftime("%b %d %H:%M", sec)
end

local function append_perm_chunks(chunks, stat_type, perms_str)
  local type_char = stat_type == "directory" and "d"
    or (stat_type == "link" and "l" or "-")
  local type_hl = stat_type == "directory" and "OilDiredDir"
    or (stat_type == "link" and "OilDiredLink" or "OilDiredDash")
  table.insert(chunks, { type_char, type_hl })

  local cur_text = ""
  local cur_hl = nil
  for i = 1, #perms_str do
    local ch = perms_str:sub(i, i)
    local hl = PERM_HIGHLIGHTS[ch] or "OilDiredDash"
    if hl == cur_hl then
      cur_text = cur_text .. ch
    else
      if cur_hl then
        table.insert(chunks, { cur_text, cur_hl })
      end
      cur_text = ch
      cur_hl = hl
    end
  end
  if cur_hl then
    table.insert(chunks, { cur_text, cur_hl })
  end
end

local function build_row_chunks(row, max_size)
  local chunks = {}
  append_perm_chunks(chunks, row.stat_type, row.perms)

  local pad_len = math.max(0, max_size - (#row.size_num + #row.size_unit))
  local spacer = string.rep(" ", pad_len + 1)
  if row.stat_type == "directory" then
    table.insert(chunks, { spacer .. row.size_num, "OilDiredDash" })
  else
    table.insert(chunks, { spacer, "OilDiredDash" })
    table.insert(chunks, { row.size_num, "OilDiredSize" })
    if row.size_unit ~= "" then
      table.insert(chunks, { row.size_unit, "OilDiredSizeUnit" })
    end
  end

  table.insert(chunks, { " " .. row.mtime .. " ", "OilDiredTime" })
  return chunks
end

local function chunks_width(chunks)
  local width = 0
  for _, chunk in ipairs(chunks) do
    width = width + vim.api.nvim_strwidth(chunk[1])
  end
  return width
end

local function clean_winhighlight(winhl)
  if not winhl or not winhl:find("OilWinBar", 1, true) then
    return nil
  end
  local kept = {}
  for part in winhl:gmatch("[^,]+") do
    if part ~= "WinBar:OilWinBar" and part ~= "WinBarNC:OilWinBar" then
      table.insert(kept, part)
    end
  end
  return table.concat(kept, ",")
end

local function restore_non_oil_win_options(bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  if require("oil.util").is_oil_bufnr(bufnr) then
    return
  end

  for _, winid in ipairs(vim.fn.win_findbuf(bufnr)) do
    if vim.api.nvim_win_is_valid(winid) then
      if vim.wo[winid].winbar == OIL_WINBAR then
        vim.wo[winid].winbar = ""
      end

      if vim.wo[winid].signcolumn == "yes:2" then
        vim.wo[winid].signcolumn = vim.go.signcolumn
      end

      local cleaned = clean_winhighlight(vim.wo[winid].winhighlight)
      if cleaned ~= nil then
        vim.wo[winid].winhighlight = cleaned
      end
    end
  end
end

local function sync_ls_virt_text(bufnr)
  if not is_local_oil_buf(bufnr) or vim.b[bufnr].oil_rendering then
    return
  end

  local state = buf_state[bufnr]
  if not state then
    return
  end

  vim.api.nvim_buf_clear_namespace(bufnr, ls_ns, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local blank_chunks = state.prefix_width > 0
    and { { string.rep(" ", state.prefix_width), "OilDiredDash" } }
    or nil

  for lnum, line in ipairs(lines) do
    local id_prefix = line:match("^(/%d+ )")
    if id_prefix then
      local id = tonumber(id_prefix:sub(2, -2))
      local chunks = id and state.by_id[id] or blank_chunks
      if chunks then
        vim.api.nvim_buf_set_extmark(bufnr, ls_ns, lnum - 1, #id_prefix, {
          virt_text = chunks,
          virt_text_pos = "inline",
          right_gravity = false,
        })
      end
    elseif blank_chunks then
      vim.api.nvim_buf_set_extmark(bufnr, ls_ns, lnum - 1, 0, {
        virt_text = blank_chunks,
        virt_text_pos = "inline",
        right_gravity = false,
      })
    end
  end
end

local function render_ls_virt_text(bufnr)
  if not is_local_oil_buf(bufnr) or vim.b[bufnr].oil_rendering then
    return
  end

  local oil = require("oil")
  local dir = oil.get_current_dir(bufnr)
  if not dir then
    stat_cache[bufnr] = nil
    buf_state[bufnr] = nil
    avail_cache[bufnr] = nil
    vim.api.nvim_buf_clear_namespace(bufnr, ls_ns, 0, -1)
    return
  end

  -- Refresh cached disk availability when directory renders
  avail_cache[bufnr] = { dir = dir, text = compute_available(dir) }

  local perms_mod = require("oil.adapters.files.permissions")
  local current_year = vim.fn.strftime("%Y")
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local rows = {}
  local max_size = 1

  for lnum, line in ipairs(lines) do
    if line:match("^/%d+ ") then
      local entry = oil.get_entry_on_line(bufnr, lnum)
      if entry and entry.id and entry.id ~= 0 and entry.name then
        local stat = get_lstat(bufnr, dir, entry.name)
        if stat then
          local size_num, size_unit = format_size_parts(stat)
          max_size = math.max(max_size, #size_num + #size_unit)
          table.insert(rows, {
            id = entry.id,
            stat_type = stat.type,
            perms = perms_mod.mode_to_str(stat.mode),
            size_num = size_num,
            size_unit = size_unit,
            mtime = format_mtime(stat.mtime and stat.mtime.sec or 0, current_year),
          })
        end
      end
    end
  end

  stat_cache[bufnr] = nil

  local by_id = {}
  local prefix_width = 0
  for _, row in ipairs(rows) do
    local chunks = build_row_chunks(row, max_size)
    by_id[row.id] = chunks
    prefix_width = math.max(prefix_width, chunks_width(chunks))
  end

  buf_state[bufnr] = {
    by_id = by_id,
    prefix_width = prefix_width,
  }
  sync_ls_virt_text(bufnr)
end

local function schedule_render(bufnr)
  if pending_render[bufnr] then
    return
  end
  pending_render[bufnr] = true
  vim.schedule(function()
    pending_render[bufnr] = nil
    render_ls_virt_text(bufnr)
  end)
end

function M.guard_prefix_delete(key)
  local col = vim.api.nvim_win_get_cursor(0)[2]
  local line = vim.api.nvim_get_current_line()
  local id_prefix = line:match("^(/%d+ )")
  if not id_prefix then
    return key
  end

  local count = math.max(1, vim.v.count)
  if col <= #id_prefix then
    return ""
  end
  if key == "X" and (col - count) < #id_prefix then
    local allowed = col - #id_prefix
    return allowed > 0 and (tostring(allowed) .. "X") or ""
  end
  return key
end

function M.open_in_finder()
  local dir = require("oil").get_current_dir()
  if dir then
    vim.ui.open(dir)
  end
end

function M.highlight_filename(entry, is_hidden, _, _, bufnr)
  if is_hidden or entry.type ~= "file" or not is_local_oil_buf(bufnr) then
    return nil
  end

  local dir = require("oil").get_current_dir(bufnr)
  if not dir then
    return nil
  end

  local stat = get_lstat(bufnr, dir, entry.name)
  if stat and stat.mode and bit.band(stat.mode, 73) ~= 0 then
    return "OilDiredExecFile"
  end
  return nil
end

function M.winbar()
  local winid = vim.g.statusline_winid
  if not winid or not vim.api.nvim_win_is_valid(winid) then
    return ""
  end

  local bufnr = vim.api.nvim_win_get_buf(winid)
  if vim.bo[bufnr].filetype ~= "oil" then
    return ""
  end

  local dir = require("oil").get_current_dir(bufnr)
  if dir and is_local_oil_buf(bufnr) then
    local path = dir == "/" and "/" or dir:gsub("/$", "")
    return (" " .. path .. ":" .. get_available(bufnr, dir)):gsub("%%", "%%%%")
  end
  return (" " .. vim.api.nvim_buf_get_name(bufnr)):gsub("%%", "%%%%")
end

function M.setup()
  if is_setup then
    return
  end
  is_setup = true

  set_highlights()

  local group = vim.api.nvim_create_augroup("oil_dired", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = set_highlights,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter" }, {
    group = group,
    callback = function(args)
      restore_non_oil_win_options(args.buf)
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "OilEnter",
    callback = function(args)
      local bufnr = args.data and args.data.buf or args.buf
      if bufnr then
        schedule_render(bufnr)
      end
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
      stat_cache[args.buf] = nil
      buf_state[args.buf] = nil
      avail_cache[args.buf] = nil
      pending_render[args.buf] = nil
    end,
  })

  local oil_util = require("oil.util")
  local orig_set_highlights = oil_util.set_highlights
  rawset(oil_util, "set_highlights", function(bufnr, highlights)
    orig_set_highlights(bufnr, highlights)
    schedule_render(bufnr)
  end)
end

return M
