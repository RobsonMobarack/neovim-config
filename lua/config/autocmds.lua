-- Global editor autocommands.

local M = {}

function M.setup()
	-- Global LSP Keymaps
	vim.api.nvim_create_autocmd("LspAttach", {
		group = vim.api.nvim_create_augroup("UseLspConfig", { clear = true }),
		callback = function(ev)
			local opts = { noremap = true, silent = true, buffer = ev.buf }
			vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
			vim.keymap.set("n", "K", function()
				vim.lsp.buf.hover({ border = "rounded" })
			end, opts)
			vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
			vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
			vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
			vim.keymap.set("n", "<leader>f", function()
				vim.lsp.buf.format({ async = true })
			end, opts)
			vim.keymap.set("i", "<C-k>", function()
				vim.lsp.buf.signature_help({ border = "rounded" })
			end, opts)
			vim.keymap.set("n", "<leader>ih", function()
				local is_enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
				vim.lsp.inlay_hint.enable(not is_enabled, { bufnr = ev.buf })
			end, { noremap = true, silent = true, buffer = ev.buf, desc = "Toggle Inlay Hints" })
		end,
	})
end

return M
