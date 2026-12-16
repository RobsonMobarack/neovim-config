local M = {}

function M.setup(dap)
	-- Debug settings for C and C++ (Single File + CMake)
	local cpp_dap_configs = {
		{
			name = "Debug Single File",
			type = "codelldb",
			request = "launch",
			program = function()
				-- Points to the compiled file in the current directory
				local file = vim.fn.expand("%:r")
				local extension = (vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1) and ".exe" or ""
				return vim.fn.getcwd() .. "/" .. file .. extension
			end,
			cwd = "${workspaceFolder}",
			stopOnEntry = false,
		},
		{
			name = "Debug CMake Target",
			type = "codelldb",
			request = "launch",
			program = function()
				-- Dynamically detects the name of the project's root folder
				local project_name = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
				local is_win = vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1
				local ext = is_win and ".exe" or ""

				-- Possible paths where CMake generators typically save the binary
				local candidate_paths = {
					vim.fn.getcwd() .. "/build/" .. project_name .. ext,
					vim.fn.getcwd() .. "/build/Debug/" .. project_name .. ext,
					vim.fn.getcwd() .. "/build/Release/" .. project_name .. ext,
				}

				for _, path in ipairs(candidate_paths) do
					if vim.fn.executable(path) == 1 then
						return path
					end
				end

				-- Fallback: If the binary has a different name or is located in a custom subfolder
				return vim.fn.input("Path to the executable: ", vim.fn.getcwd() .. "/build/", "file")
			end,
			cwd = "${workspaceFolder}",
			stopOnEntry = false,
		},
	}

	-- Applies to C and C++
	dap.configurations.c = cpp_dap_configs
	dap.configurations.cpp = cpp_dap_configs
end

return M
