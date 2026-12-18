-- Self-contained wrapper fixtures. Run from the configuration root.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local project = require("config.java.project")
local build = require("config.java.build")
local join = vim.fs.joinpath
local base = vim.fn.tempname() .. " Java build"
local windows = require("core.platform").is_windows

local function write(path, lines)
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	assert(vim.fn.writefile(lines or {}, path) == 0)
	return path
end

local function fixture(root, name)
	local path = join(root, name)
	if windows then
		-- cmd splits unquoted '=' in numbered parameters. Preserve the full command tail.
		write(path, { "@echo off", ">task.txt echo %*", "exit /b 0" })
	else
		write(path, { "#!/bin/sh", 'echo "$*" > task.txt' })
		assert(vim.fn.setfperm(path, "rwx------") == 1)
	end
end

local completed
local notify = vim.notify
vim.notify = function(message, level, options)
	if message:match(" OK$") or message:match(" failed$") then completed = message end
	if not message:match(" failed$") then notify(message, level, options) end
end

local function run(root, action, expected, bang)
	completed = nil
	local marker = join(root, "task.txt")
	vim.fn.delete(marker)
	vim.cmd((bang and "JavaBuild! " or "JavaBuild ") .. action)
	assert(vim.wait(5000, function() return completed ~= nil end), "Task timed out")
	assert(completed:match(" OK$"), completed)
	assert(vim.fn.filereadable(marker) == 1, "Wrapper did not create " .. marker)
	local actual = vim.fn.readfile(marker)[1]
	assert(actual == expected, ("Expected %q, got %s"):format(expected, vim.inspect(actual)))
end

local function check()
	local root = join(base, "Maven root")
	local module = join(root, "core")
	local source = write(join(module, "src", "Main.java"))
	vim.fn.mkdir(join(root, ".git"), "p")
	assert(not project.resolve(source, nil, windows))
	write(join(root, "pom.xml"))
	write(join(module, "pom.xml"))
	fixture(root, windows and "mvnw.cmd" or "mvnw")
	local p = assert(project.resolve(source, nil, windows))
	assert(p.wrapper and p.root == root and p.tool == "maven")
	assert(project.resolve(source, module, windows).root == module)
	vim.cmd.edit(vim.fn.fnameescape(source))
	vim.cmd("source after/ftplugin/java.lua")
	run(root, "build", "-B -ntp -Dstyle.color=never package")
	run(root, "test", "-B -ntp -Dstyle.color=never test")
	run(root, "compile", "-B -ntp -Dstyle.color=never clean compile", true)
	run(root, "test", "-B -ntp -Dstyle.color=never clean test", true)
	run(root, "build", "-B -ntp -Dstyle.color=never clean package", true)
	run(root, "clean", "-B -ntp -Dstyle.color=never clean", true)
	local items = build.diagnostics(root, {
		"[ERROR] " .. source .. ":[9,13] cannot find symbol",
		"core/src/Main.java:12: error: bad type",
	})
	assert(#items == 2 and items[1].filename == source and items[1].col == 13)
	assert(items[2].filename == source and items[2].lnum == 12)

	-- Maven on Windows can print a drive path with a leading slash.
	local drive = "C:/Temp/0 Maven Quickfix/src/main/java/example/Main.java"
	local diagnostic = "[ERROR] /" .. drive .. ":[3,24] cannot find symbol"
	local errors = build.diagnostics("C:/Temp/0 Maven Quickfix", {
		diagnostic, "[ERROR] BUILD FAILURE", diagnostic,
		diagnostic:gsub("cannot find symbol", "different error"),
		(diagnostic:gsub("3,24", "3,25")),
	})
	assert(#errors == 3 and errors[2].text == "different error" and errors[3].col == 25)
	local item = errors[1]
	assert(item.filename == drive, "Unexpected Maven path: " .. item.filename)
	assert(item.lnum == 3 and item.col == 24 and item.text == "cannot find symbol")
	assert(build.diagnostics("/tmp", { diagnostic })[1].filename == "/" .. drive)
	if windows and source:match("^%a:/") then
		local errors = build.diagnostics(root, { "[ERROR] /" .. source .. ":[1,1] bad type" })
		vim.fn.setqflist(errors, " ")
		assert(vim.fn.getqflist()[1].bufnr == vim.api.nvim_get_current_buf())
	end

	root = join(base, "Gradle root")
	write(join(root, "settings.gradle.kts"))
	write(join(root, "app", "build.gradle.kts"))
	source = write(join(root, "app", "src", "App.java"))
	fixture(root, windows and "gradlew.bat" or "gradlew")
	p = assert(project.resolve(source, nil, windows))
	assert(p.wrapper and p.root == root and p.tool == "gradle")
	vim.cmd.edit(vim.fn.fnameescape(source))
	vim.cmd("source after/ftplugin/java.lua")
	run(root, "compile", "--console=plain classes")
	run(root, "build", "--console=plain build")
	run(root, "clean", "--console=plain clean")
	run(root, "compile", "--console=plain clean classes", true)
	run(root, "test", "--console=plain clean test", true)
	run(root, "build", "--console=plain clean build", true)
	local script = windows and { "@echo off", "echo app/src/App.java:12: error: bad type", "exit /b 1" }
		or { "#!/bin/sh", "echo 'app/src/App.java:12: error: bad type' >&2", "exit 1" }
	write(p.executable, script)
	local buf = vim.api.nvim_get_current_buf()
	completed = nil
	vim.cmd("JavaBuild compile")
	assert(vim.wait(5000, function() return completed ~= nil end))
	local failure = assert(vim.fn.getqflist()[1])
	assert(failure.bufnr == buf and failure.lnum == 12)
	vim.cmd("cclose")
	fixture(root, windows and "gradlew.bat" or "gradlew")
	run(root, "compile", "--console=plain classes")
	assert(#vim.fn.getqflist() == 0)
	write(join(root, "app", "pom.xml"))
	assert(not project.resolve(source, nil, windows))
end

local ok, err = pcall(check)
vim.notify = notify
vim.fn.delete(base, "rf")
assert(ok, err)
print("Java build discovery, wrappers and diagnostics: OK")
