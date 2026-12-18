local M = {}

function M.setup()
	-- Keep nvim-lspconfig's project detection and buffer-local :LspEslintFixAll.
	-- Apply lint fixes on demand and leave formatting on save to none-ls.
	vim.lsp.config("eslint", {
		settings = { format = false },
	})
end

return M
