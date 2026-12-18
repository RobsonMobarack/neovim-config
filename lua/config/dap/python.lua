local M = {}
local windows = require("core.platform").is_windows
local join = vim.fs.joinpath

local environment = require("config.python")
M.resolve = environment.resolve

function M.adapter()
	local ok, settings = pcall(require, "mason.settings")
	local root = ok and settings.current.install_root_dir or join(vim.fn.stdpath("data"), "mason")
	return environment.venv(join(root, "packages", "debugpy", "venv"))
end

local function interpreter()
	local path = M.resolve()
	if not path then error("No Python interpreter found. Check :DapPythonInfo") end
	return path
end

local function use_internal_console()
	return windows and vim.g.dap_python_terminal ~= true
end

function M.setup()
	local adapter = M.adapter()
	local internal = use_internal_console()
	vim.api.nvim_create_user_command("DapPythonInfo", function()
		local path, source, root = M.resolve()
		local client = vim.lsp.get_clients({ name = "pyright", bufnr = 0 })[1]
		local pyright = client and vim.tbl_get(client.settings, "python", "pythonPath")
		vim.print({
			pyright = pyright or (client and "server default" or "not attached"),
			shutdown = require("config.dap.python_shutdown").status,
			adapter = adapter, adapter_executable = vim.fn.executable(adapter) == 1,
			python = path or "unavailable", source = source, root = root,
		})
	end, { force = true, desc = "Inspect debugpy and project Python paths" })

	local python = require("dap-python")
	python.setup(adapter)
	if windows then
		local adapters = require("dap").adapters
		local resolve = adapters.python
		adapters.python = function(callback, config, ...)
			return resolve(function(spec)
				if config.request == "launch" and spec.type == "executable"
					and spec.args and spec.args[1] == "-m" and spec.args[2] == "debugpy.adapter" then
					spec.options = spec.options or {}
					spec.options.initialize_timeout_sec = spec.options.initialize_timeout_sec or 10
					spec.options.python_grace = true
					-- Keep debugpy attached to avoid a separate Windows console.
					if config.console == "internalConsole" then
						spec.options.detached = false
					end
				end
				callback(spec)
			end, config, ...)
		end
	end
	python.resolve_python = interpreter
	for _, profile in ipairs(require("dap").configurations.python or {}) do
		if profile.type == "python" and profile.request == "launch"
			and not profile.python and not profile.pythonPath
			and (profile.name == "file" or profile.name == "file:args" or profile.name == "file:doctest") then
			-- Avoid runInTerminal for ordinary Windows file launches.
			if internal then
				profile.console = "internalConsole"
				profile.redirectOutput = true
			end
			profile.pythonPath = interpreter
			profile.cwd = function()
				local _, _, root = M.resolve()
				return root
			end
		end
	end
end

return M
