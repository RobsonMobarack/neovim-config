-- Global editor keymaps.

local IS_WINDOWS = require("core.platform").is_windows

local M = {}

function M.setup_osv()
	-----------------------------------------------------------
	-- Key Bind for One Small Step for Vimkind
	-- Specific shortcut for connecting to the Lua debugger (OSV) ignoring the filetype.
	-----------------------------------------------------------
	-- Starts the OSV server in the current Neovim instance
	vim.keymap.set("n", "<leader>ds", function()
		local ok, osv = pcall(require, "osv")
		if ok then
			osv.launch({ port = 8086 })
			vim.notify("The OSV server is running on port 8086. Use another Neovim window to connect.", vim.log.levels.INFO)
		else
			vim.notify("OSV plugin not found.", vim.log.levels.ERROR)
		end
	end, { desc = "Lua: Start OSV Server" })

	-- Connects to an existing instance
	vim.keymap.set("n", "<leader>dl", function()
		require("dap").run({
			type = "nlua",
			request = "attach",
			name = "Attach to running Neovim instance",
		})
	end, { desc = "Lua: Attach to OSV" })
end

function M.setup()
	-- space + s saves the file
	vim.keymap.set("n", "<leader>s", ":write<CR>", { silent = true })

	-- space + h to clear search highlight
	vim.keymap.set("n", "<leader>h", ":noh<CR>", { silent = true })

	-- Shortcut to run/debug the current Java class (requires nvim-dap configured in jdtls)
	vim.keymap.set("n", "<leader>dr", function()
		local dap = require("dap")
		-- Attempts to continue an existing session or start a new one (runs the main method)
		dap.continue()
	end, { desc = "Java: Run/Debug Main Class" })

	-- Shortcut to terminate the Java debug session
	vim.keymap.set("n", "<leader>dq", function()
		require("dap").terminate()
		require("dap").repl.close()
		require("dapui").close()
	end, { desc = "Java: Terminate Debug/App" })

	-- Forces the sending of the Hot Code Replace command to the JVM via DAP.
	vim.keymap.set("n", "<leader>jh", function()
		local session = require("dap").session()
		if session then
			session:request("redefineClasses", nil, function(err)
				if err then
					vim.notify("Error in HCR: " .. vim.inspect(err), vim.log.levels.ERROR)
				else
					vim.notify("Hot Code Replace injected successfully!", vim.log.levels.INFO)
				end
			end)
		else
			vim.notify("No active debug sessions.", vim.log.levels.WARN)
		end
	end, { desc = "Java: Force Hot Code Replace (HCR)" })

	-- Force incremental compilation of the current file (Manual trigger for HotSwap)
	vim.keymap.set(
		"n",
		"<leader>jb",
		"<Cmd>lua require('jdtls').compile('incremental')<CR>",
		{ desc = "Java: Build/Compile Incremental (Trigger HCR)" }
	)

	vim.keymap.set("n", "<leader>dt", function()
		require("dapui").toggle()
	end, { desc = "Debug: Toggle UI" })

	-- ==========================================
	-- Advanced Debug Navigation (nvim-dap)
	-- ==========================================

	-- Breakpoint Management
	vim.keymap.set("n", "<leader>db", function()
		require("dap").toggle_breakpoint()
	end, { desc = "Debug: Toggle Breakpoint" })
	vim.keymap.set("n", "<leader>dB", function()
		require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
	end, { desc = "Debug: Conditional Breakpoint" })
	vim.keymap.set("n", "<leader>dx", function()
		require("dap").clear_breakpoints()
	end, { desc = "Debug: Clear all Breakpoints" })

	-- Flow Controls (You can use the F keys or the Leader key)
	vim.keymap.set("n", "<F9>", function()
		require("dap").continue()
	end, { desc = "Debug: Start/Continue" })
	vim.keymap.set("n", "<leader>dc", function()
		require("dap").continue()
	end, { desc = "Debug: Start/Continue" })

	vim.keymap.set("n", "<F10>", function()
		require("dap").step_over()
	end, { desc = "Debug: Step Over" })
	vim.keymap.set("n", "<leader>do", function()
		require("dap").step_over()
	end, { desc = "Debug: Step Over" })

	vim.keymap.set("n", "<F11>", function()
		require("dap").step_into()
	end, { desc = "Debug: Step Into" })
	vim.keymap.set("n", "<leader>di", function()
		require("dap").step_into()
	end, { desc = "Debug: Step Into" })

	vim.keymap.set("n", "<F12>", function()
		require("dap").step_out()
	end, { desc = "Debug: Step Out" })
	vim.keymap.set("n", "<leader>du", function()
		require("dap").step_out()
	end, { desc = "Debug: Step Out (Up)" })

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
