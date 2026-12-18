vim.opt.runtimepath:prepend(vim.fn.getcwd())
local setup = require("config.lsp.pyright").before_init
local join = vim.fs.joinpath
local base = vim.fn.tempname() .. " Python"
local first, second = join(base, "one"), join(base, "two")
local prompts = 0
vim.env.VIRTUAL_ENV, vim.env.CONDA_PREFIX = nil, nil
vim.api.nvim_list_uis = function() return { {} } end
vim.fn.confirm = function(_, _, default)
	assert(default == 2)
	prompts = prompts + 1
	return prompts == 1 and 1 or 2
end

local function check(root, explicit)
	local python = { pythonPath = explicit, analysis = { autoSearchPaths = true } }
	setup({}, { root_dir = root, settings = { python = python } })
	assert(python.analysis.autoSearchPaths)
	return python.pythonPath
end

for _, windows in ipairs({ false, true }) do
	package.loaded["core.platform"] = { is_windows = windows }
	package.loaded["config.python"] = nil
	local env = require("config.python")
	local a, b = env.venv(join(first, ".venv")), env.venv(join(second, "venv"))
	vim.fn.executable = function(path) return (path == a or path == b) and 1 or 0 end
	prompts = 0
	assert(check(first, "custom") == "custom")
	assert(check(first) == a and check(first) == a and prompts == 1)
	assert(check(second) == nil and prompts == 2)
	assert(check(first) == a)
	assert(check(nil) == nil)
	package.loaded["config.dap.python"] = nil
	assert(require("config.dap.python").resolve == env.resolve)
end
print("Pyright workspace selection and interpreter trust: OK")
