-- Editor options, filetypes and providers.

local M = {}

function M.setup()
	---------------------------------------------------------------
	-- ======================== ENV VARS ==========================
	---------------------------------------------------------------

	-- Forces ESLint 9 to use the old configuration (.eslintrc.json)
	-- vim.env.ESLINT_USE_FLAT_CONFIG = "false"

	---------------------------------------------------------------
	-- =============== Custom Filetype Detection ==================
	---------------------------------------------------------------
	vim.filetype.add({
		pattern = {
			-- Angular: Ensure template files use the correct Treesitter parser
			[".*%.component%.html"] = "htmlangular",
			[".*/src/app/.*%.html"] = "htmlangular",
		},
	})

	---------------------------------------------------------------
	-- =============== Basic Editor Settings =====================
	---------------------------------------------------------------

	-- Tabs & indentation behavior
	vim.opt.expandtab = true -- Use spaces instead of tabs
	vim.opt.tabstop = 2 -- How many spaces a tab counts for
	vim.opt.softtabstop = 2 -- Spaces inserted when pressing <Tab>
	vim.opt.shiftwidth = 2 -- Indentation width
	vim.opt.smarttab = true -- Context-aware tab behavior
	vim.opt.autoindent = true -- Maintain indent from previous line
	vim.opt.smartindent = true -- Smarter automatic indentation

	-- User interface
	vim.opt.number = true -- Show line numbers
	vim.opt.relativenumber = true -- Relative line numbers for easier movement
	vim.opt.mouse = "a" -- Enable mouse support
	vim.opt.termguicolors = true -- Enable 24-bit color
	vim.opt.signcolumn = "yes" -- Keep the sign column always visible
	vim.opt.completeopt = "menuone,noselect" -- Completion behavior
	vim.opt.updatetime = 250 -- Faster updates (affects diagnostics)
	vim.opt.timeoutlen = 300 -- Shorter keymap timeout for better UX

	vim.opt.fileformat = "unix"
	vim.opt.fileformats = { "unix", "dos" }

	-- Persistent undo
	vim.opt.undofile = true

	-- Leader keys (for custom shortcuts)
	vim.g.mapleader = " "
	vim.g.maplocalleader = "\\"
end

function M.setup_providers()
	-- block provider
	vim.g.loaded_node_provider = 0
	vim.g.loaded_python3_provider = 0
	vim.g.loaded_perl_provider = 0
	vim.g.loaded_ruby_provider = 0
end

function M.setup_treesitter()
	---------------------------------------------------------------
	-- =============== Native Treesitter (Nvim 0.12+) =============
	---------------------------------------------------------------

	-- Enables Treesitter-based highlighting and indentation globally
	vim.opt.syntax = "off" -- Disables legacy regex-based syntax in Vim
	vim.opt.foldmethod = "expr"
	vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
	vim.opt.foldenable = false -- Prevents files from opening completely collapsed
end

return M
