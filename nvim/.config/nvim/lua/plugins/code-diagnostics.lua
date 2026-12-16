return {
  {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = { "LspAttach", "DiagnosticChanged" },
    init = function()
      vim.diagnostic.config({
        underline = {
          severity = { min = vim.diagnostic.severity.INFO },
        },
        virtual_text = false,
        update_in_insert = false,
        severity_sort = true,
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = "",
            [vim.diagnostic.severity.WARN] = "",
            [vim.diagnostic.severity.HINT] = "",
            [vim.diagnostic.severity.INFO] = "",
          },
        },
      })

      vim.keymap.set("n", "<leader>vd", function()
        vim.diagnostic.open_float()
      end)

      vim.keymap.set("n", "<leader>vdy", function()
        local lnum = vim.api.nvim_win_get_cursor(0)[1] - 1
        local diags = vim.diagnostic.get(0, { lnum = lnum })
        if #diags == 0 then
          vim.notify("No diagnostic on current line", vim.log.levels.INFO)
          return
        end

        local file = vim.fn.expand("%:.")
        if file == "" then
          file = "[No Name]"
        end

        local messages = {}
        for _, d in ipairs(diags) do
          table.insert(messages, string.format("%s:%d: %s", file, d.lnum + 1, d.message))
        end

        local text = table.concat(messages, "\n")
        vim.fn.setreg("+", text)
        vim.notify("Yanked diagnostic to clipboard", vim.log.levels.INFO)
      end)

      vim.keymap.set("n", "<leader>vdY", function()
        local diags = vim.diagnostic.get()
        if #diags == 0 then
          vim.notify("No diagnostics in workspace", vim.log.levels.INFO)
          return
        end

        local severity_labels = {
          [vim.diagnostic.severity.ERROR] = "ERROR",
          [vim.diagnostic.severity.WARN] = "WARN",
          [vim.diagnostic.severity.INFO] = "INFO",
          [vim.diagnostic.severity.HINT] = "HINT",
        }

        table.sort(diags, function(a, b)
          if a.bufnr ~= b.bufnr then
            return vim.api.nvim_buf_get_name(a.bufnr) < vim.api.nvim_buf_get_name(b.bufnr)
          end
          if a.lnum ~= b.lnum then
            return a.lnum < b.lnum
          end
          return a.severity < b.severity
        end)

        local messages = {}
        for _, d in ipairs(diags) do
          local name = vim.api.nvim_buf_get_name(d.bufnr)
          local file = name ~= "" and vim.fn.fnamemodify(name, ":.") or "[No Name]"
          local sev = severity_labels[d.severity] or "DIAG"
          table.insert(messages, string.format("%s:%d: [%s] %s", file, d.lnum + 1, sev, d.message))
        end

        vim.fn.setreg("+", table.concat(messages, "\n"))
        vim.notify(string.format("Yanked %d diagnostics to clipboard", #messages),
          vim.log.levels.INFO)
      end, { desc = "Yank all workspace diagnostics" })
    end,
    opts = {
      preset = "classic",
      options = {
        use_icons_from_diagnostic = true,
        multilines = {
          enabled = true,
        },
      },
    },
  },
  {
    "artemave/workspace-diagnostics.nvim",
    lazy = true,
    init = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("WorkspaceDiagnostics", { clear = true }),
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if not client then
            return
          end

          if client:supports_method("workspace/diagnostic", args.buf) then
            vim.lsp.buf.workspace_diagnostics({ client_id = client.id })
          else
            require("workspace-diagnostics").populate_workspace_diagnostics(client, args.buf)
          end
        end,
      })
    end,
  },
}
