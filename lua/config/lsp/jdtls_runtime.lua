-- Resolve the Java executable, Eclipse launcher and optional Lombok agent.
local platform = require("core.platform")
local M = {}

local function server_home()
	local executable = vim.fn.exepath("jdtls")
	if executable == "" then
		return nil
	end
	local path = vim.fs.normalize(executable)
	if platform.is_windows then
		local scoop = path:match("^(.*)/shims/[^/]+$")
		if scoop then
			return vim.fs.joinpath(scoop, "apps", "jdtls", "current")
		end
	else
		path = vim.uv.fs_realpath(path) or path
	end
	return vim.fs.dirname(vim.fs.dirname(path))
end

function M.find_lombok(repository, fallback)
	local best, jar
	if vim.fn.isdirectory(repository) == 1 then
		for version in vim.fs.dir(repository) do
			if version:match("^%d+%.%d+%.%d+$") then
				local path = vim.fs.joinpath(repository, version, "lombok-" .. version .. ".jar")
				if vim.fn.filereadable(path) == 1 and (not best or vim.version.lt(best, version)) then
					best, jar = version, path
				end
			end
		end
	end
	return jar or (vim.fn.filereadable(fallback) == 1 and fallback or nil)
end

-- globpath treats commas as separators and brackets as patterns.
function M.find_launcher(home)
	for _, dir in ipairs({ vim.fs.joinpath(home, "plugins"), home }) do
		local matches = {}
		if vim.fn.isdirectory(dir) == 1 then
			for name in vim.fs.dir(dir) do
				if name:match("^org%.eclipse%.equinox%.launcher_.*%.jar$") then
					local path = vim.fs.joinpath(dir, name)
					if vim.fn.filereadable(path) == 1 then table.insert(matches, path) end
				end
			end
		end
		if #matches == 1 then return matches[1] end
		if #matches > 1 then
			return nil, ("Expected one Eclipse launcher in %s, found %d"):format(dir, #matches)
		end
	end
	return nil, "No readable Eclipse launcher in " .. home
end

function M.command(workspace)
	local java = vim.fn.exepath("java")
	if java == "" then
		return nil, "Java executable not found on PATH"
	end
	local home = server_home()
	if not home then
		return nil, "JDTLS not found on PATH"
	end
	local system = platform.is_windows and "win" or platform.is_macos and "mac" or "linux"
	local config = vim.fs.joinpath(home, "config_" .. system)
	if vim.fn.isdirectory(config) == 0 then
		return nil, "Missing JDTLS configuration directory: " .. config
	end
	local launcher, err = M.find_launcher(home)
	if not launcher then return nil, err end

	local cmd = {
		java,
		"-Declipse.application=org.eclipse.jdt.ls.core.id1",
		"-Dosgi.bundles.defaultStartLevel=4",
		"-Declipse.product=org.eclipse.jdt.ls.core.product",
		"-Xmx1g",
		"--add-modules=ALL-SYSTEM",
		"--add-opens", "java.base/java.util=ALL-UNNAMED",
		"--add-opens", "java.base/java.lang=ALL-UNNAMED",
	}
	if vim.g.jdtls_debug_log then
		vim.list_extend(cmd, { "-Dlog.protocol=true", "-Dlog.level=ALL" })
	end
	local lombok = M.find_lombok(
		vim.fn.expand("~/.m2/repository/org/projectlombok/lombok"),
		vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "lombok-nightly", "lombok.jar")
	)
	if lombok then
		table.insert(cmd, "-javaagent:" .. lombok)
	end
	return vim.list_extend(cmd, { "-jar", launcher, "-configuration", config, "-data", workspace })
end

return M
