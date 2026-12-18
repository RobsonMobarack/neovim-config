local M = {}

-- The test runner and coverage agent run outside the Eclipse OSGi container.
local excluded = {
	["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true,
	["jacocoagent.jar"] = true,
}

local function collect(paths, packages, package_name, pattern)
	local dir = vim.fs.joinpath(packages, package_name, "extension", "server")
	if vim.fn.isdirectory(dir) == 0 then return end

	for name in vim.fs.dir(dir) do
		if name:match(pattern) and not excluded[name] then
			local path = vim.fs.joinpath(dir, name)
			if vim.fn.filereadable(path) == 1 then
				table.insert(paths, path)
			end
		end
	end
end

function M.discover(packages)
	local paths = {}
	collect(paths, packages, "java-debug-adapter", "^com%.microsoft%.java%.debug%.plugin%-.+%.jar$")
	collect(paths, packages, "java-test", "%.jar$")
	table.sort(paths)
	return paths
end

function M.configure(config, packages)
	if not packages then
		local ok, settings = pcall(require, "mason.settings")
		local root = ok and settings.current.install_root_dir or vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
		packages = vim.fs.joinpath(root, "packages")
	end

	-- Keep track of paths offered to this client, including the initial handshake.
	local offered = {}
	local function new_bundles()
		local added = {}
		for _, path in ipairs(M.discover(packages)) do
			if not offered[path] then
				offered[path] = true
				table.insert(added, path)
			end
		end
		return added
	end

	config.init_options = config.init_options or {}
	config.init_options.bundles = new_bundles()
	config.commands = config.commands or {}
	config.commands["_java.reloadBundles.command"] = new_bundles
end

return M
