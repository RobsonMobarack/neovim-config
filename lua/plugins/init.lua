-- Assemble plugin specs in their original declaration order.
-- Pass this list directly to Lazy; do not auto-import this directory.

local ui = require("plugins.ui")
local debugging = require("plugins.debugging")
local ai = require("plugins.ai")
local lsp = require("plugins.lsp")
local completion = require("plugins.completion")
local editor = require("plugins.editor")
local navigation = require("plugins.navigation")
local formatting = require("plugins.formatting")
local git = require("plugins.git")
local treesitter = require("plugins.treesitter")

return {
	ui.snacks,
	debugging.mason_dap,
	debugging.dap_python,
	debugging.osv,
	ai.avante,
	lsp.jdtls,
	lsp.lazydev,
	debugging.dap,
	debugging.dap_ui,
	completion.luasnip,
	completion.blink,
	editor.autopairs,
	editor.neogen,
	ui.gruvbox,
	ui.transparent,
	navigation.file_operations,
	navigation.neo_tree,
	navigation.window_picker,
	formatting.none_ls,
	navigation.trouble,
	ui.indent_blankline,
	git.neogit,
	editor.comment,
	lsp.lspconfig,
	navigation.fzf_lua,
	navigation.telescope,
	treesitter.treesitter,
}
