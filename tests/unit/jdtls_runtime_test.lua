-- Run from the configuration root with nvim --headless -u NONE -i NONE -n -l tests/unit/jdtls_runtime_test.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local runtime = require("config.lsp.jdtls_runtime")
local dir = vim.fn.tempname()
local repository = vim.fs.joinpath(dir, "local repository")
local fallback = vim.fs.joinpath(dir, "mason", "lombok.jar")

local function create(path)
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	assert(vim.fn.writefile({}, path) == 0)
	return path
end

local function check()
	assert(runtime.find_lombok(repository, fallback) == nil)
	create(fallback)
	assert(runtime.find_lombok(repository, fallback) == fallback)
	create(vim.fs.joinpath(repository, "1.18.8", "lombok-1.18.8.jar"))
	local expected = create(vim.fs.joinpath(repository, "1.18.46", "lombok-1.18.46.jar"))
	create(vim.fs.joinpath(repository, "1.18.48", "lombok-1.18.48-sources.jar"))
	create(vim.fs.joinpath(repository, "1.18.48", "lombok-1.18.48-javadoc.jar"))
	assert(runtime.find_lombok(repository, fallback) == expected)
end

local ok, err = pcall(check)
vim.fn.delete(dir, "rf")
assert(ok, err)
print("JDTLS Lombok discovery: OK")
