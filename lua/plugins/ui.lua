-- User interface and visual plugins.

return {
	-----------------------------------------------------------
	-- Snacks.nvim: Utility library used by several plugins
	-----------------------------------------------------------
	snacks = {
		"folke/snacks.nvim",
		lazy = false,
		priority = 1000,
		opts = {},
	},

	-----------------------------------------------------------
	-- Colorscheme: Gruvbox
	-----------------------------------------------------------
	gruvbox = {
		"ellisonleao/gruvbox.nvim",
		priority = 1000,
		config = function()
			require("gruvbox").setup({
				terminal_colors = true, -- add neovim terminal colors
				undercurl = true,
				underline = true,
				bold = true,
				italic = {
					strings = true,
					emphasis = true,
					comments = true,
					operators = false,
					folds = true,
				},
				strikethrough = true,
				invert_selection = false,
				invert_signs = false,
				invert_tabline = false,
				inverse = true, -- invert background for search, diffs, statuslines and errors
				contrast = "", -- can be "hard", "soft" or empty string
			})
			vim.cmd.colorscheme("gruvbox")
		end,
	},

	-----------------------------------------------------------
	-- transparent.nvim
	-----------------------------------------------------------
	transparent = {
		"xiyaowong/transparent.nvim",
		lazy = false,
		config = function()
			-- Optional, you don't have to run setup.
			require("transparent").setup({
				-- table: default groups
				groups = {
					"Normal",
					"NormalNC",
					"Comment",
					"Constant",
					"Special",
					"Identifier",
					"Statement",
					"PreProc",
					"Type",
					"Underlined",
					"Todo",
					"String",
					"Function",
					"Conditional",
					"Repeat",
					"Operator",
					"Structure",
					"LineNr",
					"NonText",
					"SignColumn",
					"CursorLine",
					"CursorLineNr",
					"StatusLine",
					"StatusLineNC",
					"EndOfBuffer",
				},
				-- table: additional groups that should be cleared
				extra_groups = {},
				-- table: groups you don't want to clear
				exclude_groups = {},
				-- function: code to be executed after highlight groups are cleared
				-- Also the user event "TransparentClear" will be triggered
				on_clear = function() end,
			})
		end,
	},

	-----------------------------------------------------------
	-- Indent-blankline.nvim setup
	-----------------------------------------------------------
	indent_blankline = {
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		opts = {},
	},
}
