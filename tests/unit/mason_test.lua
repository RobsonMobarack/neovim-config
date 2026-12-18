-- Exercise the real setup functions without installing packages or starting servers.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local settings = {}
local function capture(name)
	package.loaded[name] = { setup = function(opts) settings[name] = opts end }
end
capture("mason-lspconfig")
capture("mason-nvim-dap")
capture("mason-tool-installer")
for _, name in ipairs({ "codebook", "clangd", "eslint", "rust_analyzer" }) do
	package.loaded["config.lsp." .. name] = { setup = function() end }
end

for _, windows in ipairs({ true, false }) do
	package.loaded["core.platform"] = { is_windows = windows }
	require("config.dap.mason").setup()
	require("plugins.lsp").lspconfig.config()
	assert(vim.lsp.config.angularls.workspace_required == true)
	local lsp = settings["mason-lspconfig"]
	local dap = settings["mason-nvim-dap"]
	local tools = settings["mason-tool-installer"].ensure_installed
	assert(vim.deep_equal(lsp.automatic_enable, lsp.ensure_installed))
	assert(#lsp.ensure_installed == (windows and 18 or 19))
	assert(vim.tbl_contains(lsp.ensure_installed, "bashls") == (not windows))
	assert(vim.tbl_contains(lsp.ensure_installed, "eslint"))
	assert(not vim.tbl_contains(lsp.ensure_installed, "jdtls"))
	assert(vim.tbl_contains(dap.ensure_installed, "bash") == (not windows))
	assert((dap.handlers.bash ~= nil) == windows)
	assert(dap.automatic_installation == false)
	for _, name in ipairs({ "python", "codelldb" }) do
		assert(vim.tbl_contains(dap.ensure_installed, name) and dap.handlers[name])
	end
	for _, name in ipairs({ "debugpy", "codelldb", "eslint_d", "cspell", "gotestsum" }) do
		assert(not vim.tbl_contains(tools, name))
	end
	for _, name in ipairs({ "java-debug-adapter", "java-test", "stylua", "prettier", "prettierd" }) do
		assert(vim.tbl_contains(tools, name))
	end
end
print("Mason package lists and setup: OK")
