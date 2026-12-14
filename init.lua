---------------------------------------------------------------
-- =============== Command tracker ============================
---------------------------------------------------------------
-- require("command_tracker").setup()

-- ============================================================
-- Neovim Configuration File
-- Author: Robson Mobarack
-- GitHub: github.com/RobsonMobarack/neovim-config
-- ============================================================

local options = require("config.options")
local keymaps = require("config.keymaps")

options.setup()
require("config.diagnostics").setup()
options.setup_providers()

keymaps.setup_osv()
require("config.autocmds").setup()
keymaps.setup()

require("config.bootstrap").setup()
options.setup_treesitter()

---------------------------------------------------------------
-- =============== Lazy Plugin Setup ==========================
---------------------------------------------------------------

require("lazy").setup({
	rocks = { enabled = false },
	spec = require("plugins"),
	checker = { enabled = true },
	git = {
		timeout = 600, -- Your custom timeout
	},
})

keymaps.setup_compile()

---------------------------------------------------------------
-- =============== UI Overrides (Force Borders) ===============
---------------------------------------------------------------

-- Force edges on Hover (Shift+K) and Signature Help
local _border = "rounded"

-- 2. Hack to ensure borders in windows that use the standard open_floating_preview API
-- This addresses cases where plugins use the LSP utility function directly.
local orig_util_open_floating_preview = vim.lsp.util.open_floating_preview
function vim.lsp.util.open_floating_preview(contents, syntax, opts, ...)
	opts = opts or {}
	opts.border = opts.border or _border
	return orig_util_open_floating_preview(contents, syntax, opts, ...)
end

-- ========================== End of File ========================
