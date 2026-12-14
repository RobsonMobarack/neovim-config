-- Editing and documentation helpers.

return {
	-----------------------------------------------------------
	-- Autopairs: To close brackets, quotes, etc. automatically
	-----------------------------------------------------------
	autopairs = {
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		config = true,
	},

	-----------------------------------------------------------
	-- Neogen: Document generator via Treesitter
	-----------------------------------------------------------
	neogen = {
		"danymat/neogen",
		config = function()
			require("neogen").setup({
				enabled = true,
				languages = {
					-- Specific configuration for Java/JS/TS (Docstrings)
					java = { template = { annotation_convention = "javadoc" } },
					typescript = { template = { annotation_convention = "jsdoc" } },
					javascript = { template = { annotation_convention = "jsdoc" } },
				},
			})
		end,
		keys = {
			{
				"<leader>nf",
				function()
					require("neogen").generate()
				end,
				desc = "Generate Docstring (Function/Class)",
			},
		},
	},

	-----------------------------------------------------------
	-- Comment-nvim setup
	-----------------------------------------------------------
	comment = {
		"numToStr/Comment.nvim",
		opts = { padding = true },
		mappings = { basic = true, extra = true },
	},
}
