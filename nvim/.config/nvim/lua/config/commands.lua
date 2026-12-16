-- Benchmarking command
vim.api.nvim_create_user_command("Bench", function(opts)
  require("extensions.bench.bench").run(tonumber(opts.args))
end, { nargs = "?", desc = "Benchmark Neovim startup time" })
