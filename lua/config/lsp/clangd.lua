-- clangd language server configuration.

local IS_WINDOWS = require("core.platform").is_windows

local M = {}

-- Only allow concrete compiler paths. clangd interprets this option as a
-- comma-separated list of globs and can execute a matching driver.
local function windows_options(cmd)
	local compiler = require("config.cpp.compiler")
	local paths, seen = {}, {}
	local mingw = true
	for _, lang in ipairs({ "c", "cpp" }) do
		local path = compiler.resolve(lang)
		local name = path and vim.fs.basename(path):lower():gsub("%.exe$", "") or ""
		if name ~= "x86_64-w64-mingw32-clang" and name ~= "x86_64-w64-mingw32-clang++" then
			mingw = false
		end
		if path and path:match("^%a:/") and not path:find("[,*?%[%]{}]")
			and name ~= "cl" and name ~= "clang-cl" and not seen[path:lower()] then
			seen[path:lower()] = true
			table.insert(paths, (path:gsub("%.[Ee][Xx][Ee]$", ".exe")))
		end
	end
	if #paths > 0 then table.insert(cmd, "--query-driver=" .. table.concat(paths, ",")) end
	if mingw then return { fallbackFlags = { "--target=x86_64-w64-mingw32" } } end
end

function M.setup(capabilities)
	-------------------------------------------------------
	-- Clangd LSP configuration (Cross-platform: Windows/Linux/macOS)
	-------------------------------------------------------
	local clangd_cmd = {
		"clangd",
		"--background-index",
		"--clang-tidy",
		"--header-insertion=iwyu",
		"--completion-style=detailed",
		"--function-arg-placeholders",
		"--fallback-style=llvm",
	}

	local init_options
	if IS_WINDOWS then
		clangd_cmd[1] = vim.fn.exepath("clangd")
		if clangd_cmd[1] == "" then clangd_cmd[1] = "clangd" end
		init_options = windows_options(clangd_cmd)
	end

	local clangd_capabilities = vim.tbl_deep_extend("force", capabilities, {
		offsetEncoding = { "utf-16" },
	})

	local database = require("config.cpp.database")
	vim.lsp.config("clangd", {
		root_dir = database.root_dir,
		before_init = database.before_init,
		cmd = clangd_cmd,
		init_options = init_options,
		capabilities = clangd_capabilities,
	})
end

return M
