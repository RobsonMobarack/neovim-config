local M = {}
local choices = {}

-- Pyright can execute the interpreter to discover import paths. Do not
-- silently run a project-local executable on opening an unfamiliar checkout.
local function trusted(path)
	if vim.env.VIRTUAL_ENV and vim.fs.normalize(vim.env.VIRTUAL_ENV) == vim.fs.dirname(vim.fs.dirname(path)) then
		return true
	end
	if choices[path] == nil then
		choices[path] = #vim.api.nvim_list_uis() > 0 and vim.fn.confirm(
			"Allow Pyright to run this Python for this Neovim session?\n" .. path,
			"&Yes\n&No", 2
		) == 1
	end
	return choices[path]
end

function M.before_init(_, config)
	local root = config.root_dir
	if not root or root == "" then return end
	config.settings.python = config.settings.python or {}
	local python = config.settings.python
	if python.pythonPath and python.pythonPath ~= "" then return end
	local path, source = require("config.python").resolve_dir(root)
	if not path then return end
	if (source == ".venv" or source == "venv") and not trusted(path) then return end
	python.pythonPath = path
end

function M.setup()
	vim.lsp.config("pyright", { before_init = M.before_init })
end

return M
