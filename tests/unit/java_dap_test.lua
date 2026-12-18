-- Run in a fresh Neovim process with -u NONE -l tests/unit/java_dap_test.lua.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local spec = require("plugins.lsp").jdtls

local function check(windows, interactive, expected)
	package.loaded["core.platform"] = { is_windows = windows }
	vim.g.java_dap_integrated_terminal = interactive
	local options
	local starts = 0
	package.loaded["jdtls"] = {
		setup_dap = function(opts)
			assert(not options, "adapter registered twice")
			options = opts
		end,
	}
	package.loaded["config.lsp.java"] = {
		start_or_attach = function()
			assert(options, "adapter must be configured before JDTLS starts")
			starts = starts + 1
		end,
	}
	spec.config()
	vim.api.nvim_exec_autocmds("FileType", { pattern = "java" })
	assert(starts == 2)
	assert(options.hotcodereplace == "auto")
	assert(options.config_overrides.console == expected)
	vim.api.nvim_clear_autocmds({ event = "FileType", pattern = "java" })
end

check(true, nil, "internalConsole")
check(true, true, nil)
check(false, nil, nil)
print("Java DAP initialization and console defaults: OK")
