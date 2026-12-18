-- Use each plugin's own identifiers. Return fresh lists for each setup.
local M = {}

function M.packages()
	local servers = {
		"lua_ls",
		"ts_ls",
		"pyright",
		"gopls",
		"rust_analyzer",
		"html",
		"cssls",
		"cssmodules_ls",
		"emmet_ls",
		"cmake",
		"clangd",
		"dockerls",
		"docker_compose_language_service",
		"jsonls",
		"yamlls",
		"eslint",
		"angularls",
		"codebook",
	}
	local adapters = { "python", "codelldb" }
	if not require("core.platform").is_windows then
		table.insert(servers, "bashls")
		table.insert(adapters, "bash")
	end

	return {
		servers = servers,
		adapters = adapters,
		tools = { "prettier", "prettierd", "stylua", "java-debug-adapter", "java-test" },
	}
end

return M
