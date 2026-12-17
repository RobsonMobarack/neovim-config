local M = {}

function M.setup()
	require("mason-nvim-dap").setup({
		ensure_installed = { "python", "bash" },
		automatic_installation = true,

		-- Install Python through Mason. Let dap-python own its profiles.
		handlers = {
			codelldb = function() end,
			python = function() end,
		},
	})
end

return M
