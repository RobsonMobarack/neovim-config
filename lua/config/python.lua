local M = {}
local windows = require("core.platform").is_windows
local join = vim.fs.joinpath

function M.venv(dir)
	if windows then return join(dir, "Scripts", "python.exe") end
	return join(dir, "bin", "python")
end

local function usable(path)
	if not path or path == "" then return false end
	if windows and path:lower():gsub("\\", "/"):match("/microsoft/windowsapps/python3?%.exe$") then
		return false
	end
	return vim.fn.executable(path) == 1
end

local markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "Pipfile", ".git" }

function M.resolve_dir(start)
	local dir = start
	local root = start
	while dir do
		for _, name in ipairs({ ".venv", "venv" }) do
			local path = M.venv(join(dir, name))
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
	if active and active ~= "" and usable(M.venv(active)) then
		return M.venv(active), "VIRTUAL_ENV", root
	end
	local conda = vim.env.CONDA_PREFIX
	if conda and conda ~= "" then
		local path = windows and join(conda, "python.exe") or M.venv(conda)
		if usable(path) then return path, "CONDA_PREFIX", root end
	end
	local names = windows and { "python", "python3" } or { "python3", "python" }
	for _, name in ipairs(names) do
		local path = vim.fn.exepath(name)
		if usable(path) then return path, "PATH", root end
	end
	return nil, "unavailable", root
end

function M.resolve(buf)
	local file = vim.api.nvim_buf_get_name(buf or 0)
	return M.resolve_dir(file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd())
end

return M
