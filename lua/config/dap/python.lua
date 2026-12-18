local M = {}
local windows = require("core.platform").is_windows
local join = vim.fs.joinpath

local function venv(dir)
	if windows then return join(dir, "Scripts", "python.exe") end
	return join(dir, "bin", "python")
end

function M.adapter()
	local ok, settings = pcall(require, "mason.settings")
	local root = ok and settings.current.install_root_dir or join(vim.fn.stdpath("data"), "mason")
	return venv(join(root, "packages", "debugpy", "venv"))
end

local function usable(path)
	if not path or path == "" then return false end
	if windows and path:lower():gsub("\\", "/"):match("/microsoft/windowsapps/python3?%.exe$") then
		return false
	end
	return vim.fn.executable(path) == 1
end

local markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "Pipfile", ".git" }

function M.resolve(buf)
	local file = vim.api.nvim_buf_get_name(buf or 0)
	local start = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
	local dir = start
	local root = start
	while dir do
		for _, name in ipairs({ ".venv", "venv" }) do
			local path = venv(join(dir, name))
			if usable(path) then return path, name, dir end
		end
		local boundary = false
		for _, marker in ipairs(markers) do
			if vim.uv.fs_stat(join(dir, marker)) then boundary = true break end
		end
		if boundary then
			root = dir
			break
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then break end
		dir = parent
	end

	local active = vim.env.VIRTUAL_ENV
	if active and active ~= "" and usable(venv(active)) then
		return venv(active), "VIRTUAL_ENV", root
	end
	local conda = vim.env.CONDA_PREFIX
	if conda and conda ~= "" then
		local path = windows and join(conda, "python.exe") or venv(conda)
		if usable(path) then return path, "CONDA_PREFIX", root end
	end
	local names = windows and { "python", "python3" } or { "python3", "python" }
	for _, name in ipairs(names) do
		local path = vim.fn.exepath(name)
		if usable(path) then return path, "PATH", root end
	end
	return nil, "unavailable", root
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
		vim.print({
			shutdown = require("config.dap.python_shutdown").status,
			adapter = adapter, adapter_executable = usable(adapter),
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
