---------------------------------------------------------------
-- Configuration health check
---------------------------------------------------------------

local M = {}

local health = vim.health

---------------------------------------------------------------
-- Executable checks
---------------------------------------------------------------

local function check_executable(name, required)
	local path = vim.fn.exepath(name)

	if path ~= "" then
		health.ok(name .. ": " .. vim.fs.normalize(path))
		return true
	end

	local message = name .. " not found in PATH"

	if required then
		health.error(message)
	else
		health.warn(message)
	end

	return false
end

local function check_any_executable(names, required)
	for _, name in ipairs(names) do
		local path = vim.fn.exepath(name)

		if path ~= "" then
			health.ok(name .. ": " .. vim.fs.normalize(path))

			return true
		end
	end

	local message = "None found in PATH: " .. table.concat(names, ", ")

	if required then
		health.error(message)
	else
		health.warn(message)
	end

	return false
end

---------------------------------------------------------------
-- Environment
---------------------------------------------------------------

local function check_environment()
	health.start("Environment")

	local os_info = vim.uv.os_uname()

	health.info("OS: " .. os_info.sysname)
	health.info("Architecture: " .. os_info.machine)
	health.info("Neovim: " .. tostring(vim.version()))
	health.info("Shell: " .. vim.o.shell)

	if vim.fn.has("nvim-0.12") == 1 then
		health.ok("Neovim >= 0.12")
	else
		health.error("Neovim >= 0.12 is required")
	end

	local directories = {
		"config",
		"data",
		"state",
		"cache",
		"log",
	}

	for _, name in ipairs(directories) do
		health.info(name .. ": " .. vim.fs.normalize(vim.fn.stdpath(name)))
	end
end

---------------------------------------------------------------
-- Core dependencies
---------------------------------------------------------------

local function check_core()
	health.start("Core dependencies")

	check_executable("git", true)
	check_executable("curl", true)
	check_executable("tar", true)
end

---------------------------------------------------------------
-- Search and navigation
---------------------------------------------------------------

local function check_search()
	health.start("Search and navigation")

	check_executable("rg", false)
	check_any_executable({ "fd", "fdfind" }, false)
	check_executable("fzf", false)
end

---------------------------------------------------------------
-- Native compilation
---------------------------------------------------------------

local function check_compilation()
	health.start("Native compilation and Treesitter")
	health.info("Run :ToolchainCheck to compile, link and run temporary C, C++ and Rust programs.")

	check_any_executable({
		"clang",
		"gcc",
		"cc",
		"cl",
		"zig",
	}, false)

	check_executable("tree-sitter", false)
	check_executable("make", false)

	if vim.fn.has("win32") == 1 then
		check_any_executable({
			"7z",
			"7za",
		}, false)

		check_executable("powershell", false)
	else
		check_executable("unzip", false)
	end
end

---------------------------------------------------------------
-- Development environments
---------------------------------------------------------------

local function check_languages()
	health.start("JavaScript and TypeScript")

	check_executable("node", false)
	check_executable("npm", false)

	health.start("Python")

	check_any_executable({
		"python3",
		"python",
	}, false)

	health.start("Java")

	check_executable("java", false)
	check_executable("javac", false)
	check_executable("jdtls", false)
	check_executable("mvn", false)
	check_executable("gradle", false)

	health.start("C and C++")

	check_executable("cmake", false)
	check_executable("ninja", false)

	health.start("Go")

	check_executable("go", false)

	health.start("Rust")

	check_executable("rustc", false)
	check_executable("cargo", false)
	check_executable("rustup", false)
	check_executable("rustfmt", false)
	check_executable("cargo-clippy", false)
	check_executable("rust-analyzer", false)
end

---------------------------------------------------------------
-- Health check entry point
---------------------------------------------------------------

function M.check()
	check_environment()
	check_core()
	check_search()
	check_compilation()
	check_languages()
end

return M
