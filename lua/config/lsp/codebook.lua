-- codebook language server configuration.

local M = {}

function M.setup()
	-------------------------------------------------------
	-- Codebook LSP configuration
	-------------------------------------------------------
	vim.lsp.config("codebook", {
		filetypes = {
			"markdown",
			"text",
			"javascript",
			"javascriptreact",
			"typescript",
			"typescriptreact",
			"json",
			"yaml",
			"html",
			"css",
			"lua",
		},

		init_options = {
			logLevel = "warn",
			checkWhileTyping = false,
			diagnosticSeverity = "information",
		},
	})
end

return M
