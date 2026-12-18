vim.opt.runtimepath:prepend(vim.fn.getcwd())
local bundles = require("config.lsp.jdtls_bundles")
local packages = vim.fs.joinpath(vim.fn.tempname(), "Mason [test]", "packages")
local command = "_java.reloadBundles.command"

local function create(pkg, name)
	local dir = vim.fs.joinpath(packages, pkg, "extension", "server")
	vim.fn.mkdir(dir, "p")
	local path = vim.fs.joinpath(dir, name)
	assert(vim.fn.writefile({}, path) == 0)
	return path
end

local function check()
	assert(vim.tbl_isempty(bundles.discover(packages)))
	local debug_jar = create("java-debug-adapter", "com.microsoft.java.debug.plugin-0.53.2.jar")
	create("java-debug-adapter", "unrelated.jar")
	assert(vim.deep_equal(bundles.discover(packages), { debug_jar }))

	local junit5 = create("java-test", "junit-jupiter-api_5.14.4.jar")
	local junit6 = create("java-test", "junit-jupiter-api_6.0.1.jar")
	create("java-test", "com.microsoft.java.test.runner-jar-with-dependencies.jar")
	create("java-test", "jacocoagent.jar")
	create("java-test", "README.txt")

	local config = {}
	bundles.configure(config, packages)
	assert(vim.deep_equal(config.init_options.bundles, { debug_jar, junit5, junit6 }))
	local reload = config.commands[command]
	assert(vim.json.encode(reload()) == "[]")
	local plugin = create("java-test", "com.microsoft.java.test.plugin-0.43.1.jar")
	assert(vim.deep_equal(reload(), { plugin }))
	assert(vim.tbl_isempty(reload()))
	local other = {}
	bundles.configure(other, packages)
	assert(#other.init_options.bundles == 4)
	assert(#config.init_options.bundles == 3)
end

local ok, err = pcall(check)
vim.fn.delete(vim.fs.dirname(packages), "rf")
assert(ok, err)
print("JDTLS bundle discovery and synchronization: OK")
