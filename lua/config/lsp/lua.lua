local M = {}

local function canonical(path)
	local normalized = vim.fs.normalize(vim.uv.fs_realpath(path) or path)
	return require("core.platform").is_windows and normalized:lower() or normalized
end

-- Only add Neovim libraries to Neovim workspaces. Leave normal LuaLS
-- runtime selection and project-defined settings alone.
function M.enabled(root)
	if vim.g.lazydev_enabled == false or not root or root == "" or root == "single" then
		return false
	end
	local function exists(name)
		return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil
	end
	if exists(".luarc.json") or exists(".luarc.jsonc") then
		return false
	end
	if canonical(root) == canonical(vim.fn.stdpath("config")) or exists(".lazydev") then
		return true
	end
	local name = vim.fs.basename(root):lower()
	local function directory(path)
		return vim.fn.isdirectory(vim.fs.joinpath(root, path)) == 1
	end
	return directory("lua") and (directory("plugin") or name:sub(-5) == ".nvim" or name:sub(1, 5) == "nvim-")
end

return M
