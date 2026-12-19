vim.opt.runtimepath:prepend(vim.fn.getcwd())
local enabled = require("config.lsp.lua").enabled
local opts = require("plugins.lsp").lazydev.opts
assert(opts.enabled == enabled and opts.integrations.lspconfig == false)

local root = vim.fn.tempname() .. " Lua workspaces"
local function project(name)
	local path = vim.fs.joinpath(root, name)
	vim.fn.mkdir(path .. "/lua", "p")
	return path
end

local ok, err = pcall(function()
	assert(not enabled(nil) and not enabled("") and not enabled("single"))
	local plain = project("standalone")
	assert(not enabled(plain))
	local plugin = project("demo.nvim")
	assert(enabled(plugin) and enabled(project("nvim-demo")))
	assert(not enabled(plain))
	local custom = project("custom")
	vim.fn.mkdir(custom .. "/plugin")
	assert(enabled(custom))
	vim.fn.writefile({}, plain .. "/.lazydev")
	assert(enabled(plain))
	vim.fn.writefile({ "{}" }, plain .. "/.luarc.jsonc")
	assert(not enabled(plain))
	vim.fn.writefile({ "{}" }, custom .. "/.luarc.json")
	assert(not enabled(custom))
	vim.g.lazydev_enabled = false
	assert(not enabled(plugin))
end)
vim.fn.delete(root, "rf")
assert(ok, err)
print("Lua workspace isolation: OK")
