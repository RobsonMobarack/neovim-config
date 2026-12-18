local M = {}
local join = vim.fs.joinpath

local function has(dir, file)
	return vim.fn.filereadable(join(dir, file)) == 1
end

-- Keep build selection independent of the running JDTLS workspace.
local function find_root(source, override)
	local tool, root
	local dir = override and vim.fs.abspath(override) or vim.fs.dirname(source)
	while dir and dir ~= "" do
		local pom = has(dir, "pom.xml")
		local settings = has(dir, "settings.gradle") or has(dir, "settings.gradle.kts")
		local gradle = settings or has(dir, "build.gradle") or has(dir, "build.gradle.kts")
		if pom and gradle then
			return nil, "Both Maven and Gradle descriptors found in " .. dir
		end
		if pom or gradle then
			local current = pom and "maven" or "gradle"
			if tool and tool ~= current then break end
			tool = current
			if pom or settings or not root then root = dir end
			if settings or (pom and (has(dir, "mvnw") or has(dir, "mvnw.cmd"))) then break end
		end
		local parent = vim.fs.dirname(dir)
		if override or parent == dir or vim.uv.fs_stat(join(dir, ".git")) then break end
		dir = parent
	end
	if not root then return nil, "No Maven or Gradle project found" end
	return { tool = tool, root = root }
end

function M.resolve(source, override, windows)
	if source == "" and not override then return nil, "Open a named Java buffer" end
	local project, err = find_root(source, override)
	if not project then return nil, err end
	local maven = project.tool == "maven"
	local wrapper = maven and "mvnw" or "gradlew"
	local name = maven and "mvn" or "gradle"
	if windows then
		local suffix = maven and ".cmd" or ".bat"
		wrapper, name = wrapper .. suffix, name .. suffix
	end
	local path = join(project.root, wrapper)
	project.wrapper = has(project.root, wrapper)
	if project.wrapper then
		project.executable = path
		if not windows and vim.fn.executable(path) ~= 1 then
			project.error = "Wrapper is not executable: " .. path
		end
	else
		project.executable = vim.fn.exepath(name)
		if project.executable == "" then
			project.error = "Missing " .. wrapper .. " and no " .. name .. " on PATH"
		elseif windows and has(project.root, name) then
			project.error = "Local " .. name .. " shadows the PATH installation"
		end
	end
	-- cmd.exe receives only fixed names and flags. Paths with spaces stay in cwd.
	if windows then
		project.command = { vim.env.ComSpec or "cmd.exe", "/d", "/c", project.wrapper and (".\\" .. wrapper) or name }
	else
		project.command = { project.executable }
	end
	return project
end

return M
