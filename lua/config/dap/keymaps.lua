-- Shared debugger controls. Rust overrides launch keys in its ftplugin.
local M = {}

function M.setup_osv()
	local osv = require("config.dap.osv")
	vim.keymap.set("n", "<leader>ds", osv.start, { desc = "Lua: Start OSV server" })
	vim.keymap.set("n", "<leader>dl", osv.attach, { desc = "Lua: Attach to OSV" })
end

local function action(keys, method, desc)
	for _, key in ipairs(keys) do
		vim.keymap.set("n", key, function()
			require("dap")[method]()
		end, { desc = "Debug: " .. desc })
	end
end

function M.setup()
	action({ "<F9>", "<leader>dc", "<leader>dr" }, "continue", "Start / continue")
	action({ "<F10>", "<leader>do" }, "step_over", "Step over")
	action({ "<F11>", "<leader>di" }, "step_into", "Step into")
	action({ "<F12>", "<leader>du" }, "step_out", "Step out")
	action({ "<leader>db" }, "toggle_breakpoint", "Toggle breakpoint")
	action({ "<leader>dx" }, "clear_breakpoints", "Clear breakpoints")

	local function conditional()
		vim.ui.input({ prompt = "Breakpoint condition: " }, function(condition)
			if condition and vim.trim(condition) ~= "" then
				require("dap").set_breakpoint(condition)
			end
		end)
	end
	for _, key in ipairs({ "<leader>dp", "<leader>dB" }) do
		vim.keymap.set("n", key, conditional, { desc = "Debug: Conditional breakpoint" })
	end

	vim.keymap.set("n", "<leader>dq", function()
		local dap = require("dap")
		if dap.session() then dap.terminate() end
		dap.repl.close()
		require("dapui").close()
	end, { desc = "Debug: Terminate and close UI" })

	vim.keymap.set("n", "<leader>dt", function()
		require("dapui").toggle()
	end, { desc = "Debug: Toggle UI" })
end

function M.attach_java(bufnr)
	vim.keymap.set("n", "<leader>jb", function()
		require("jdtls").compile("incremental")
	end, { buffer = bufnr, desc = "Java: Incremental build" })

	vim.keymap.set("n", "<leader>jh", function()
		local session = require("dap").session()
		if not session or not session.config or session.config.type ~= "java" then
			return vim.notify("Select an active Java debug session first.", vim.log.levels.WARN)
		end
		session:request("redefineClasses", nil, function(err)
			if err then
				vim.notify("Hot Code Replace failed: " .. vim.inspect(err), vim.log.levels.ERROR)
			else
				vim.notify("Hot Code Replace request completed.", vim.log.levels.INFO)
			end
		end)
	end, { buffer = bufnr, desc = "Java: Hot Code Replace" })
end

return M
