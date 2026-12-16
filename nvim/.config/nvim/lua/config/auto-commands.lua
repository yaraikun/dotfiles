-- Highlight selection on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  group = vim.api.nvim_create_augroup("highlight_yank", { clear = true }),
  pattern = "*",
  desc = "highlight selection on yank",
  callback = function()
    vim.hl.hl_op({ timeout = 100, visual = true })
  end,
})

-- Restore cursor to file position in previous editing session
vim.api.nvim_create_autocmd("BufReadPost", {
  group = vim.api.nvim_create_augroup("restore_cursor", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local line_count = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= line_count then
      vim.api.nvim_win_set_cursor(0, mark)
      -- defer centering slightly so it's applied after render
      vim.schedule(function()
        vim.cmd("normal! zz")
      end)
    end
  end,
})

-- Benchmarking command
vim.api.nvim_create_user_command("Bench", function(opts)
  local runs = tonumber(opts.args) or 10
  local baseline_ms = 1500 -- Typical IDE/Electron startup (~1.5s)
  local projected_opens = 1000
  local times = {}
  local running_sum = 0
  local tmp = vim.fn.tempname()
  local log_step = math.max(1, math.floor(runs / 10))

  vim.api.nvim_echo({ { ("Bench: starting %d runs..."):format(runs), "ModeMsg" } }, true, {})

  local function fmt_int(n)
    return tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
  end

  local function report_progress(done, last_ms)
    local pct = math.floor((done / runs) * 100)
    local bar_width = 12
    local filled = math.floor((done / runs) * bar_width)
    local bar = string.rep("█", filled) .. string.rep("░", bar_width - filled)
    local avg_so_far = #times > 0 and (running_sum / #times) or 0

    local msg = ("Bench [%s] %d/%d (%d%%) | Last: %.2fms | Avg: %.2fms"):format(
      bar,
      done,
      runs,
      pct,
      last_ms or 0,
      avg_so_far
    )

    local log_to_messages = (done % log_step == 0) or (done == runs)
    vim.api.nvim_echo({ { msg, "ModeMsg" } }, log_to_messages, {})
    vim.cmd("redraw")
  end

  local function get_plugin_info()
    if vim.pack and vim.pack.get then
      local ok, pkgs = pcall(vim.pack.get, nil, { info = false })
      if ok and pkgs then
        local active = 0
        for _, p in ipairs(pkgs) do
          if p.active then
            active = active + 1
          end
        end
        return ("%d active / %d installed"):format(active, #pkgs), active
      end
    end

    local ok_lazy, lazy = pcall(require, "lazy")
    if ok_lazy and lazy.stats then
      local s = lazy.stats()
      return ("%d loaded / %d installed"):format(s.loaded, s.count), s.count
    end

    return "Unknown", 0
  end

  local function get_config_stats()
    local files, loc = 0, 0
    local function scan(dir)
      for name, ftype in vim.fs.dir(dir) do
        if name ~= ".git" then
          local path = dir .. "/" .. name
          if ftype == "directory" then
            scan(path)
          elseif ftype == "file" and (name:match("%.lua$") or name:match("%.vim$")) then
            files = files + 1
            local f = io.open(path, "r")
            if f then
              for _ in f:lines() do
                loc = loc + 1
              end
              f:close()
            end
          end
        end
      end
    end
    scan(vim.fn.stdpath("config"))
    return loc, files
  end

  local function get_specs(avg_ms)
    local uv = vim.uv or vim.loop
    local v = vim.version()
    local nvim_ver = ("v%d.%d.%d%s"):format(v.major, v.minor, v.patch, v.prerelease and "-dev" or "")
    local lua_ver = jit and jit.version or _VERSION

    local cpus = uv.cpu_info() or {}
    local cpu_model = cpus[1] and cpus[1].model:gsub("%s+", " "):gsub("^%s*(.-)%s*$", "%1") or
    "Unknown"
    local cpu_str = ("%s (%d cores)"):format(cpu_model, #cpus)

    local ram_gb = (uv.get_total_memory() or 0) / (1024 ^ 3)
    local rss_mb = (uv.resident_set_memory() or 0) / (1024 ^ 2)
    local uname = uv.os_uname()
    local os_str = ("%s %s (%s)"):format(uname.sysname, uname.release, uname.machine)

    local plugin_str, plugin_count = get_plugin_info()
    local loc, file_count = get_config_stats()
    local per_plugin = plugin_count > 0 and ("~%.2f ms/plugin"):format(avg_ms / plugin_count) or
    "N/A"

    local config_rows = {
      { "Plugins", plugin_str },
      { "Config",  ("%s lines (%d files)"):format(fmt_int(loc), file_count) },
      { "Cost",    per_plugin },
      { "Memory",  ("%.1f MB (RSS)"):format(rss_mb) },
    }

    local env_rows = {
      { "Neovim", nvim_ver },
      { "Lua",    lua_ver },
      { "CPU",    cpu_str },
      { "RAM",    ("%.0f GB"):format(ram_gb) },
      { "OS",     os_str },
    }

    return config_rows, env_rows
  end

  local function show_results()
    table.sort(times)
    local count = #times
    if count == 0 then
      vim.notify("Benchmark failed: no valid timings collected.", vim.log.levels.ERROR)
      return
    end

    local avg = running_sum / count
    local median = count % 2 == 1
      and times[math.ceil(count / 2)]
      or (times[count / 2] + times[count / 2 + 1]) / 2

    local sq_diff = 0
    for _, t in ipairs(times) do
      sq_diff = sq_diff + (t - avg) ^ 2
    end
    local stddev = math.sqrt(sq_diff / count)

    local config_rows, env_rows = get_specs(avg)
    local stats = {
      { "Runs",   tostring(count) },
      { "Low",    ("%.2f ms"):format(times[1]) },
      { "Avg",    ("%.2f ms"):format(avg) },
      { "Median", ("%.2f ms"):format(median) },
      { "High",   ("%.2f ms"):format(times[count]) },
      { "StdDev", ("±%.2f ms"):format(stddev) },
    }

    local lines = { "" }
    local highlights = {}

    local function add_section(header, rows)
      table.insert(lines,      "  " .. header)
      table.insert(highlights, { #lines - 1, 2, 2 + #header, "Title" })
      table.insert(lines,      "  " .. string.rep("─", 48))
      table.insert(highlights, { #lines - 1, 2, -1, "Comment" })

      for _, row in ipairs(rows) do
        local label = ("%-9s"):format(row[1])
        table.insert(lines,      ("  %s %s"):format(label, row[2]))
        table.insert(highlights, { #lines - 1, 2, 11, "Special" })
      end
      table.insert(lines, "")
    end

    add_section("Startup Results", stats)
    add_section("Config",          config_rows)
    add_section("Environment",     env_rows)

    local saved_min = math.max(0, (baseline_ms - avg) * projected_opens / 60000)
    local summary = ("  After opening Neovim %s times, you'd save %.1f mins"):format(
      fmt_int(projected_opens),
      saved_min
    )
    local sub_summary = ("  of your life in loading times (vs. a %.1fs IDE)!"):format(baseline_ms /
    1000)

    table.insert(lines,      summary)
    table.insert(highlights, { #lines - 1, 2, -1, "DiagnosticOk" })
    table.insert(lines,      sub_summary)
    table.insert(highlights, { #lines - 1, 2, -1, "DiagnosticOk" })
    table.insert(lines,      "")
    table.insert(lines,      "  Press q or <Esc> to close")
    table.insert(highlights, { #lines - 1, 2, -1, "Comment" })
    table.insert(lines,      "")

    local width = 54
    for _, line in ipairs(lines) do
      width = math.max(width, vim.fn.strdisplaywidth(line) + 2)
    end
    local height = #lines

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

    local ns = vim.api.nvim_create_namespace("nvim_bench")
    for _, hl in ipairs(highlights) do
      vim.api.nvim_buf_add_highlight(buf, ns, hl[4], hl[1], hl[2], hl[3])
    end

    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"

    local win = vim.api.nvim_open_win(buf, true, {
      relative = "editor",
      width = width,
      height = height,
      row = math.floor((vim.o.lines - height) / 2),
      col = math.floor((vim.o.columns - width) / 2),
      style = "minimal",
      border = "rounded",
      title = " Neovim Benchmark ",
      title_pos = "center",
    })

    local close = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
    end

    vim.keymap.set("n", "q",     close, { buffer = buf, nowait = true, silent = true })
    vim.keymap.set("n", "<Esc>", close, { buffer = buf, nowait = true, silent = true })
  end

  local function run(i)
    if i > runs then
      os.remove(tmp)
      show_results()
      return
    end

    os.remove(tmp)
    vim.system({ "nvim", "--headless", "--startuptime", tmp, "+qa" }, {}, function()
      local ms
      local f = io.open(tmp, "r")
      if f then
        local last
        for line in f:lines() do
          if line:match("%S") then
            last = line
          end
        end
        f:close()
        ms = last and tonumber(last:match("^%s*(%d+%.%d+)"))
        if ms then
          table.insert(times, ms)
          running_sum = running_sum + ms
        end
      end
      vim.schedule(function()
        report_progress(i, ms)
        run(i + 1)
      end)
    end)
  end

  run(1)
end, { nargs = "?" })
