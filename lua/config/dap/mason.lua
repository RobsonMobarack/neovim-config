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
		ensure_installed = require("config.mason").packages().adapters,
		automatic_installation = false, -- Only install explicitly listed adapters.
		handlers = handlers,
	})
end

return M
