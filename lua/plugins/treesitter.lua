-- Parser installation and Tree-sitter integration.

return {
	-----------------------------------------------------------
	-- Treesitter: syntax highlighting and parsing
	-----------------------------------------------------------
	treesitter = {
		"nvim-treesitter/nvim-treesitter",
		lazy = false, -- The new nvim-treesitter does not support lazy loading
		build = ":TSUpdate",
		config = function()
			-- 1. Parser installation (Replaces ensure_installed)
			local parsers = {
				"lua",
				"vim",
				"vimdoc",
				"bash",
				"html",
				"angular",
				"typescript",
				"javascript",
				"css",
				"scss",
				"json",
				"yaml",
				"go",
				"rust",
				"toml",
				"python",
				"cpp",
				"c",
				"sql",
				"markdown",
				"markdown_inline",
				"java",
			}

			-- It is safe to call this function at initialization; it acts as a no-op if the parsers are already present.
			require("nvim-treesitter").install(parsers)

			-- 2. Highlight and Indentation Settings
			vim.api.nvim_create_autocmd("FileType", {
				pattern = "*",
				callback = function(args)
					local buf = args.buf

					-- Logic for disabling files > 100KB
					local max_filesize = 100 * 1024
					local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
					if ok and stats and stats.size > max_filesize then
						return -- Exit Treesitter without starting it to save performance
					end

					-- Starts native highlighting (Replaces highlight = { enable = true })
					pcall(vim.treesitter.start, buf)

					-- Starts indentation based on treesitter (Replaces indent = { enable = true })
					vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
}
