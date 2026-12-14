-- File navigation, fuzzy search and diagnostic views.

return {
	-----------------------------------------------------------
	-- nvim-lsp-file-operations setup (must be loaded before neo-tree)
	-----------------------------------------------------------
	file_operations = {
		"antosha417/nvim-lsp-file-operations",
		dependencies = {
			"nvim-lua/plenary.nvim",
		},
		config = function()
			require("lsp-file-operations").setup()
		end,
	},

	-----------------------------------------------------------
	-- nvim-neo-tree setup
	-----------------------------------------------------------
	neo_tree = {
		"nvim-neo-tree/neo-tree.nvim",
		branch = "v3.x",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"MunifTanjim/nui.nvim",
			"nvim-tree/nvim-web-devicons",
			"antosha417/nvim-lsp-file-operations",
		},
		config = function()
			require("neo-tree").setup({
				close_if_last_window = true,
				popup_border_style = "rounded",
				enable_git_status = true,
				enable_diagnostics = true,

				window = {
					position = "left",
					width = 35,
					mappings = {
						["<space>"] = "none",
					},
				},

				filesystem = {
					follow_current_file = { enabled = true },
					group_empty_dirs = true,
					hijack_netrw_behavior = "open_default",
				},
			})

			-- Neo-tree Keymaps
			vim.keymap.set("n", "<leader>ee", "<Cmd>Neotree show toggle<CR>", { desc = "Toggle Neo-tree" })
			vim.keymap.set(
				"n",
				"<leader>ef",
				"<Cmd>Neotree reveal toggle<CR>",
				{ desc = "Reveal current file in Neo-tree" }
			)
			vim.keymap.set("n", "<leader>ec", "<Cmd>Neotree close<CR>", { desc = "Close file explorer" })
			vim.keymap.set("n", "<leader>er", "<Cmd>Neotree refresh<CR>", { desc = "Refresh file explorer" })
			vim.keymap.set("n", "<leader>eh", "<Cmd>wincmd h<CR>", { desc = "Focus Neo-tree window" })
			vim.keymap.set("n", "<leader>el", "<Cmd>wincmd l<CR>", { desc = "Focus editor window" })
			vim.keymap.set(
				"n",
				"<leader>ed",
				"<Cmd>Neotree dir=%:p:h<CR>",
				{ desc = "Open Neo-tree in current directory" }
			)
			vim.keymap.set(
				"n",
				"<leader>eo",
				"<Cmd>Neotree float toggle<CR>",
				{ desc = "Toggle floating Neo-tree window" }
			)
		end,
	},

	window_picker = {
		"s1n7ax/nvim-window-picker",
		version = "2.*",
		config = function()
			require("window-picker").setup({
				filter_rules = {
					include_current_win = false,
					autoselect_one = true,
					bo = {
						filetype = { "neo-tree", "neo-tree-popup", "notify" },
						buftype = { "terminal", "quickfix" },
					},
				},
			})
		end,
	},

	-----------------------------------------------------------
	-- Trouble.nvim setup
	-----------------------------------------------------------
	trouble = {
		"folke/trouble.nvim",
		opts = {},
		cmd = "Trouble",
		keys = {
			{ "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
			{
				"<leader>xb",
				"<cmd>Trouble diagnostics toggle focus=false filter.buf=0<cr>",
				desc = "Buffer Diagnostics (Trouble)",
			},
			{ "<leader>cs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols (Trouble)" },
			{
				"<leader>cl",
				"<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
				desc = "LSP Definitions / references (Trouble)",
			},
			{
				"<leader>xl",
				"<cmd>Trouble loclist toggle<cr>",
				desc = "Location List (Trouble)",
			},
			{
				"<leader>xq",
				"<cmd>Trouble qflist toggle<cr>",
				desc = "Quickfix List (Trouble)",
			},
			{
				"<leader>xe",
				"<cmd>Trouble diagnostics toggle filter.severity=vim.diagnostic.severity.ERROR<cr>",
				desc = "Errors (Trouble)",
			},
			{
				"<leader>xs",
				"<cmd>DiagnosticSummary<cr>",
				desc = "Diagnostic Summary",
			},
		},
	},

	-----------------------------------------------------------
	-- FzfLua: independent fuzzy finder shortcuts
	-----------------------------------------------------------
	fzf_lua = {
		"ibhagwan/fzf-lua",
		cmd = "FzfLua",
		keys = {
			{ "<leader>zf", "<cmd>FzfLua files<cr>", desc = "FzfLua: Find files" },
			{ "<leader>zg", "<cmd>FzfLua live_grep<cr>", desc = "FzfLua: Search project text" },
			{ "<leader>zw", "<cmd>FzfLua grep_cword<cr>", desc = "FzfLua: Search word under cursor" },
			{ "<leader>zb", "<cmd>FzfLua buffers<cr>", desc = "FzfLua: Find open buffers" },
			{ "<leader>zo", "<cmd>FzfLua oldfiles<cr>", desc = "FzfLua: Find recent files" },
			{ "<leader>zl", "<cmd>FzfLua blines<cr>", desc = "FzfLua: Find lines in current buffer" },
			{ "<leader>zr", "<cmd>FzfLua resume<cr>", desc = "FzfLua: Resume previous picker" },
			{ "<leader>zk", "<cmd>FzfLua keymaps<cr>", desc = "FzfLua: Find keymaps" },
			{ "<leader>zz", "<cmd>FzfLua builtin<cr>", desc = "FzfLua: List available pickers" },
			{ "<leader>zh", "<cmd>FzfLua helptags<cr>", desc = "FzfLua: Find help tags" },
			{ "<leader>zd", "<cmd>FzfLua diagnostics_workspace<cr>", desc = "FzfLua: Find diagnostics" },
			{ "<leader>zs", "<cmd>FzfLua lsp_document_symbols<cr>", desc = "FzfLua: Find document symbols" },
			{ "<leader>zc", "<cmd>FzfLua command_history<cr>", desc = "FzfLua: Find command history" },
			{ "<leader>zt", "<cmd>FzfLua git_status<cr>", desc = "FzfLua: Find Git changes" },
		},
	},

	-----------------------------------------------------------
	-- Telescope: fuzzy finder for files and symbols
	-----------------------------------------------------------
	telescope = {
		"nvim-telescope/telescope.nvim",
		tag = "0.1.8",
		dependencies = { "nvim-lua/plenary.nvim" },
		config = function()
			local builtin = require("telescope.builtin")
			require("telescope").setup({
				defaults = { file_ignore_patterns = { "node_modules", "%.git/" } },
			})
			vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope: Find files" })
			vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope: Live grep" })
			vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope: List buffers" })
			vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope: Help tags" })
			vim.keymap.set("n", "<leader>fs", builtin.lsp_document_symbols, { desc = "Find Symbols" })
		end,
	},
}
