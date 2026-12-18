local M = {}

function M.setup()
	local windows = require("core.platform").is_windows
	local handlers = {
		codelldb = function() end,
		python = function() end, -- dap-python owns the launch profiles.
	}
	if windows then
		-- Mason also configures previously installed adapters on startup.
		handlers.bash = function() end
	end

	require("mason-nvim-dap").setup({
		ensure_installed = windows and { "python" } or { "python", "bash" },
		automatic_installation = windows and { exclude = { "bash" } } or true,
		handlers = handlers,
	})
end

return M
