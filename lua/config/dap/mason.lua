local M = {}

function M.setup()
	require("mason-nvim-dap").setup({
		ensure_installed = { "python", "bash" },
		automatic_installation = true,

		-- Keep the custom CodeLLDB adapter and delegate other adapters.
		handlers = { codelldb = function() end },
	})
end

return M
