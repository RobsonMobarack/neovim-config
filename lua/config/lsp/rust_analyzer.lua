-- Rust language server configuration. Keep upstream Cargo root detection.

local M = {}

function M.setup()
	vim.lsp.config("rust_analyzer", {
		settings = {
			["rust-analyzer"] = {
				checkOnSave = true,
				check = {
					command = "clippy",
				},
			},
		},
	})
end

return M
