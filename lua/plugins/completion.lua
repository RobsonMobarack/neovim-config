-- Completion and snippets.

return {
	-----------------------------------------------------------
	-- LuaSnip & Snippets
	-----------------------------------------------------------
	luasnip = {
		"L3MON4D3/LuaSnip",
		version = "v2.*",
		build = "make install_jsregexp",
		dependencies = {
			"rafamadriz/friendly-snippets", -- LuaSnip needs it to read JSON files
		},
		config = function()
			-- LuaSnip is responsible for loading itself
			require("luasnip.loaders.from_vscode").lazy_load()
		end,
	},

	-----------------------------------------------------------
	-- Blink.cmp: Completion plugin with support for LSPs, cmdline, signature help, and snippets
	-----------------------------------------------------------
	blink = {
		"saghen/blink.cmp",
		version = "v1.*",
		dependencies = {
			"L3MON4D3/LuaSnip",
		},
		opts = {
			-- Manual mapping to have nvim-cmp behavior
			keymap = {
				["<CR>"] = { "accept", "fallback" },
				["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
				["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
			},

			snippets = { preset = "luasnip" },

			completion = {
				-- preselect = false ensures nothing is chosen automatically
				-- auto_insert = false ensures Tab doesn't change the text in the file while navigating
				list = { selection = { preselect = false, auto_insert = false } },
				menu = { border = "rounded" },
				documentation = { window = { border = "rounded" }, auto_show = true },
			},

			sources = {
				-- add lazydev to your completion providers
				default = { "lazydev", "lsp", "path", "snippets", "buffer" },
				providers = {
					lazydev = {
						name = "LazyDev",
						module = "lazydev.integrations.blink",
						-- make lazydev completions top priority (see `:h blink.cmp`)
						score_offset = 100,
					},
				},
			},
		},
	},
}
