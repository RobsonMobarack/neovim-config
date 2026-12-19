-- Standalone test. Intercept RPC so no server or network access is required.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local setup = require("config.lsp.schemas").setup
local join = vim.fs.joinpath
local data = join(vim.fn.tempname(), "Mason with spaces")
local root = join(data, "project")
local node = join(data, "node.exe")
local configs = {}
vim.lsp.config = function(name, config) configs[name] = config end
vim.lsp.rpc.start = function(cmd, dispatchers)
	assert(dispatchers == configs)
	return cmd
end

package.loaded["core.platform"] = { is_windows = false }
setup()
assert(configs.jsonls.cmd == nil and configs.yamlls.cmd == nil)
package.loaded["core.platform"] = { is_windows = true }
setup()
vim.fn.stdpath = function(key)
	assert(key == "data")
	return data
end
local has_node, has_local, readable
vim.fn.exepath = function(name)
	assert(name == "node")
	return has_node and node or ""
end
vim.fn.executable = function(path) return path == has_local and 1 or 0 end
vim.fn.filereadable = function(path) return path == readable and 1 or 0 end

local function check(name, pkg, module, bin)
	local cmd = configs[name].cmd
	local function expect(expected)
		assert(vim.deep_equal(cmd(configs, { root_dir = root }), expected), name)
	end
	readable = join(data, "mason", "packages", pkg, "node_modules", module, "bin", bin)
	has_local = nil
	has_node = true
	expect({ node, readable, "--stdio" })
	assert(vim.deep_equal(cmd(configs, {}), { node, readable, "--stdio" }))
	has_local = join(root, "node_modules", ".bin", bin)
	expect({ has_local, "--stdio" })
	has_local = nil
	has_node = false
	expect({ bin, "--stdio" })
	has_node = true
	readable = nil
	expect({ bin, "--stdio" })
end

check("jsonls", "json-lsp", "vscode-langservers-extracted", "vscode-json-language-server")
check("yamlls", "yaml-language-server", "yaml-language-server", "yaml-language-server")
print("JSON and YAML server selection: OK")
