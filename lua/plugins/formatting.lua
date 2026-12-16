-- Formatting integration.

return {
	-----------------------------------------------------------
	-- none-ls (null-ls) setup
	-----------------------------------------------------------
	none_ls = {
		"nvimtools/none-ls.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvimtools/none-ls-extras.nvim",
		},
		config = function()
			local ok, null_ls = pcall(require, "null-ls")
			if not ok then
				vim.notify("none-ls (null-ls) not found", vim.log.levels.ERROR)
				return
			end

			local function try_require(name)
				local ok_req, mod = pcall(require, name)
				return ok_req and mod or nil
			end

			local extras_prettier = try_require("none-ls.formatting.prettierd")
			local formatting = null_ls.builtins.formatting

			local sources = {
				(extras_prettier or formatting.prettierd or formatting.prettier).with({
					disabled_filetypes = { "markdown", "md" },
				}),
				formatting.stylua,
			}

			local augroup = vim.api.nvim_create_augroup("LspFormatting", {})

			null_ls.setup({
				debug = false,
				sources = sources,
				on_attach = function(client, bufnr)
					if vim.bo[bufnr].filetype == "rust" then return end
					if client:supports_method("textDocument/formatting") then
						vim.api.nvim_clear_autocmds({ group = augroup, buffer = bufnr })
						vim.api.nvim_create_autocmd("BufWritePre", {
							group = augroup,
							buffer = bufnr,
							callback = function()
								vim.lsp.buf.format({
									filter = function(c)
										return c.name == "null-ls" or c.name == "none-ls"
									end,
									bufnr = bufnr,
								})
							end,
						})
					end
				end,
			})
		end,
	},
}
