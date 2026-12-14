-- clangd language server configuration.

local IS_WINDOWS = require("core.platform").is_windows

local M = {}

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

	if IS_WINDOWS then
		table.insert(
			clangd_cmd,
			"--query-driver=C:/Program Files/mingw-w64/**/bin/gcc.exe,C:/Program Files/mingw-w64/**/bin/g++.exe,C:/**/gcc.exe,C:/**/g++.exe,C:/**/clang.exe,C:/**/clang++.exe"
		)

		-- Auto-create %LOCALAPPDATA%\clangd\config.yaml with MinGW target if not present
		local localappdata = os.getenv("LOCALAPPDATA")
		if localappdata then
			local clangd_dir = localappdata .. "\\clangd"
			local clangd_cfg = clangd_dir .. "\\config.yaml"
			if vim.fn.isdirectory(clangd_dir) == 0 then
				vim.fn.mkdir(clangd_dir, "p")
			end
			if vim.fn.filereadable(clangd_cfg) == 0 then
				local f = io.open(clangd_cfg, "w")
				if f then
					f:write("CompileFlags:\n  Add: [--target=x86_64-w64-mingw32]\n")
					f:close()
				end
			end
		end
	end

	local clangd_capabilities = vim.tbl_deep_extend("force", capabilities, {
		offsetEncoding = { "utf-16" },
	})

	vim.lsp.config("clangd", {
		cmd = clangd_cmd,
		capabilities = clangd_capabilities,
	})
end

return M
