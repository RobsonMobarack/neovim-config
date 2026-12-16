local M = {}

function M.setup()
	local IS_WINDOWS = require("core.platform").is_windows
	local venv_path = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "debugpy", "venv")

	local python_path = IS_WINDOWS and vim.fs.joinpath(venv_path, "Scripts", "python.exe")
		or vim.fs.joinpath(venv_path, "bin", "python")

	require("dap-python").setup(python_path)
end

return M
