vim.pack.add({
	{ src = "https://github.com/lewis6991/gitsigns.nvim" },
	{ src = "https://github.com/CoreyKaylor/diffbandit.nvim" },
	{ src = "https://github.com/smnatale/remark.nvim" },
})

require("gitsigns").setup({
	current_line_blame = true,
})

require("remark").setup({
	open = "current",
	github = {
		mode = "run",
		open = true,
	},
})

local diffbandit_ready = false
vim.keymap.set("n", "<leader>db", function()
	if not diffbandit_ready then
		diffbandit_ready = true
		require("diffbandit").setup({
			git = {
				panel = {
					width = 30,
					view = "tree",
				},
			},
		})
	end
	vim.cmd("DiffBanditCommitPanel")
end, { silent = true })

vim.keymap.set("n", "<leader>rc", ":RemarkComment<cr>", { silent = true })
vim.keymap.set("v", "<leader>rc", ":'<,'>RemarkComment<cr>", { silent = true })
vim.keymap.set("n", "<leader>rd", ":RemarkDone<cr>", { silent = true })
