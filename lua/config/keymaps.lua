-- Global editor keymaps.

local IS_WINDOWS = require("core.platform").is_windows

local M = {}

M.setup_osv = require("config.dap.keymaps").setup_osv

function M.setup()
	-- space + s saves the file
	vim.keymap.set("n", "<leader>s", ":write<CR>", { silent = true })

	-- space + h to clear search highlight
	vim.keymap.set("n", "<leader>h", ":noh<CR>", { silent = true })

	require("config.dap.keymaps").setup()

	-- ==========================================
	-- Tmux
	-- ==========================================

	-- Navigate between nvim and tmux
	if not IS_WINDOWS then
		vim.keymap.set("n", "<C-k>", ":wincmd k<CR>")
		vim.keymap.set("n", "<C-j>", ":wincmd j<CR>")
		vim.keymap.set("n", "<C-h>", ":wincmd h<CR>")
		vim.keymap.set("n", "<C-l>", ":wincmd l<CR>")
	end
end

function M.setup_compile()
	---------------------------------------------------------------
	-- =============== Compile & Run C (Cross-Platform) ===========
	---------------------------------------------------------------

	vim.keymap.set("n", "<F5>", function()
		-- Save file
		vim.cmd("w")

		-- Get file name and output name (without extension)
		local file = vim.fn.expand("%")
		local output = vim.fn.expand("%:r")

		-- Build the command based on the OS
		local cmd = ""
		if IS_WINDOWS then
			-- Windows: using gcc and && for chaining, executing .exe
			cmd = string.format('!gcc -g %s -o %s && "./%s"', file, output, output)
		else
			-- Linux/macOS: using gcc and &&, executing ./output
			cmd = string.format("!gcc -g %s -o %s && ./%s", file, output, output)
		end

		-- Execute the command
		vim.cmd(cmd)
	end, { noremap = true, silent = false, desc = "Compile & run C (Auto-detect OS)" })
end

return M
