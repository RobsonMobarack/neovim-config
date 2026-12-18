-- Run from the repository root in a disposable Neovim process.
-- Real ftplugins, compilers and binaries. Simulate the target picker and DAP endpoint.
local join = vim.fs.joinpath
local directory = vim.fn.tempname() .. " C and C++"
vim.fn.mkdir(directory, "p")
vim.g.cpp_build_cache = join(directory, "cache")
vim.g.mapleader = " "
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.opt.runtimepath:append(join(vim.fn.getcwd(), "after"))
vim.cmd("filetype plugin on")

local launch, target_name, selected, failure
package.loaded.dap = {
	session = function() return nil end,
	run = function(config) launch = config end,
}
local expected_terminal = vim.fn.has("win32") == 1 and "console" or nil
local dap = require("dap")
dap.configurations = {}
dap.listeners = { before = { event_initialized = {}, event_output = {}, event_exited = {}, event_terminated = {} } }
require("config.dap.cpp").setup(dap)
for _, language in ipairs({ "c", "cpp" }) do
	assert(dap.configurations[language][1].terminal == expected_terminal, "Unexpected manual debug terminal")
end

vim.ui.select = function(items, _, callback)
	for _, item in ipairs(items) do
		if item.name == target_name then
			selected = true
			return callback(item)
		end
	end
	error("Missing target " .. tostring(target_name))
end
local notify = vim.notify
vim.notify = function(message, level)
	if level == vim.log.levels.ERROR then failure = message end
	notify(message, level)
end

local function write(file, lines)
	assert(vim.fn.writefile(lines, join(directory, file)) == 0)
end

local function check_build(file, name, expected)
	launch, target_name, selected, failure = nil, name, false, nil
	vim.cmd.edit(vim.fn.fnameescape(join(directory, file)))
	for _, key in ipairs({ "<F5>", "<F9>", " cb", " cr", " dc", " dr", " cx" }) do
		assert(vim.fn.maparg(key, "n", false, true).buffer == 1, "Missing local mapping " .. key)
	end
	vim.cmd("CppDebug")
	assert(vim.wait(250000, function() return launch ~= nil or failure ~= nil end, 50), "Build timed out")
	if failure then
		for _, item in ipairs(vim.fn.getqflist()) do print(item.text) end
		error(failure)
	end
	assert(launch.type == "codelldb" and launch.request == "launch")
	assert(launch.terminal == expected_terminal, "Unexpected build debug terminal")
	local ctx = require("config.cpp.build").context("auto")
	if ctx.mode == "cmake" then
		local cfg = { root_dir = ctx.root }
		local params = { initializationOptions = { fallbackFlags = { "-Wall" } } }
		require("config.cpp.database").before_init(params, cfg)
		assert(params.initializationOptions.compilationDatabasePath == ctx.build_dir)
		assert(params.initializationOptions.fallbackFlags[1] == "-Wall")
		assert(vim.fn.filereadable(cfg.cpp_database) == 1)
	end
	assert(not name or selected, "Expected a target picker")
	local result = vim.system({ launch.program }, { cwd = launch.cwd, text = true, timeout = 10000 }):wait()
	assert(result.code == 0 and vim.trim(result.stdout or "") == expected, vim.inspect(result))
	print((name or file) .. " (" .. require("config.cpp.build").context("auto").mode .. ") OK")
end

local function run_tests()
	write("hello world.c", { "#include <stdio.h>", 'int main(void) { puts("42"); return 0; }' })
	write("hello world.cpp", { "#include <iostream>", "int main() { std::cout << 84 << std::endl; }" })
	check_build("hello world.c", nil, "42")
	check_build("hello world.cpp", nil, "84")

	-- A C-only project must work with no usable C++ driver.
	write("CMakeLists.txt", {
		"cmake_minimum_required(VERSION 3.14)",
		"project(only_c LANGUAGES C)",
		'add_executable(only_c "hello world.c")',
	})
	local previous = vim.env.CXX
	vim.env.CXX = join(directory, "missing-compiler")
	local success, message = pcall(check_build, "hello world.c", nil, "42")
	vim.env.CXX = previous
	assert(success, message)

	write("CMakeLists.txt", {
		"cmake_minimum_required(VERSION 3.14)",
		"project(mixed LANGUAGES C CXX)",
		'add_executable(first "hello world.c")',
		'add_executable(second "hello world.cpp")',
		'set_target_properties(second PROPERTIES OUTPUT_NAME "custom name" RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/nested dir")',
	})
	check_build("hello world.c", "first", "42")
	check_build("hello world.cpp", "second", "84")
	vim.bo.filetype = "text"
	assert(vim.fn.exists(":CppBuild") == 0, "Commands leaked into another filetype")
end

local ok, message = xpcall(run_tests, debug.traceback)
assert(vim.fn.delete(directory, "rf") == 0, "Cannot clean up " .. directory)
assert(ok, message)
print("C/C++ integration: 5/5 OK")
