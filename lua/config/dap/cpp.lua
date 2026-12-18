local M = {}

-- Avoid the integrated DAP terminal teardown crash observed on Windows.
-- Keep this setting local to C/C++ so Rust retains its own launch behavior.
local debug_terminal = require("core.platform").is_windows and "console" or nil

-- Manual fallback for projects built with other tools.
function M.setup(dap)
	if debug_terminal == "console" then require("config.dap.cpp_output").setup(dap) end
	local profile = {
		name = "C/C++: Choose executable",
		type = "codelldb",
		request = "launch",
		terminal = debug_terminal,
		program = function()
			local path = vim.fn.input("Executable: ", vim.fn.expand("%:p:h") .. "/", "file")
			if vim.fn.filereadable(path) ~= 1 then return dap.ABORT end
			return vim.fn.fnamemodify(path, ":p")
		end,
		cwd = "${fileDirname}",
		stopOnEntry = false,
	}
	dap.configurations.c = { profile }
	dap.configurations.cpp = { vim.deepcopy(profile) }
end

function M.launch(root, path)
	local dap = require("dap")
	if dap.session() then return vim.notify("A debugger is already active", vim.log.levels.WARN) end
	dap.run({
		name = "C/C++: " .. vim.fs.basename(path),
		type = "codelldb",
		request = "launch",
		terminal = debug_terminal,
		program = path, cwd = root, stopOnEntry = false,
	})
end

return M
