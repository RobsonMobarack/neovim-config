-- Debug adapters and debugging interface.

local IS_WINDOWS = require("core.platform").is_windows

return {
	-----------------------------------------------------------
	-- Mason-nvim-dap: Bridge between Mason and nvim-dap
	-----------------------------------------------------------
	mason_dap = {
		"jay-babu/mason-nvim-dap.nvim",
		dependencies = {
			"mason-org/mason.nvim",
			"mfussenegger/nvim-dap",
		},
		config = function()
			require("mason-nvim-dap").setup({
				-- Ensures that the base adapters are mapped
				ensure_installed = { "python", "bash" },
				automatic_installation = true,

				-- Empty handlers delegate the default configuration to the plugin (great for Bash)
				handlers = {},
			})
		end,
	},

	-----------------------------------------------------------
	-- Nvim-dap-python: Python debugging support
	-----------------------------------------------------------
	dap_python = {
		"mfussenegger/nvim-dap-python",
		ft = "python",
		dependencies = {
			"mfussenegger/nvim-dap",
			"rcarriga/nvim-dap-ui",
		},
		config = function()
			local venv_path = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "debugpy", "venv")

			local python_path = IS_WINDOWS and vim.fs.joinpath(venv_path, "Scripts", "python.exe")
				or vim.fs.joinpath(venv_path, "bin", "python")

			require("dap-python").setup(python_path)
		end,
	},

	-----------------------------------------------------------
	-- One Small Step for Vimkind
	-----------------------------------------------------------
	osv = {
		"jbyuki/one-small-step-for-vimkind",
		dependencies = { "mfussenegger/nvim-dap" },
		config = function()
			local dap = require("dap")

			-- Configure the adapter to connect via socket
			dap.adapters.nlua = function(callback, config)
				callback({ type = "server", host = config.host or "127.0.0.1", port = config.port or 8086 })
			end

			-- Configure the launch profile in nvim-dap
			dap.configurations.lua = {
				{
					type = "nlua",
					request = "attach",
					name = "Attach to running Neovim instance",
				},
			}
		end,
	},

	-----------------------------------------------------------
	-- Nvim-dap: Configuration to work with C and C++
	-----------------------------------------------------------
	dap = {
		"mfussenegger/nvim-dap",
		config = function()
			local dap = require("dap")

			-- 1. We retrieve the actual package using the Mason API to avoid the wrappers (.cmd).
			local ok, mason_registry = pcall(require, "mason-registry")
			if ok then
				local codelldb = mason_registry.get_package("codelldb")
				local extension_path = codelldb:get_install_path() .. "/extension/"
				local codelldb_path, liblldb_path

				-- 2. We resolve native binaries according to the operating system.
				if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
					codelldb_path = extension_path .. "adapter\\codelldb.exe"
					liblldb_path = extension_path .. "lldb\\bin\\liblldb.dll"
				elseif vim.fn.has("mac") == 1 then
					codelldb_path = extension_path .. "adapter/codelldb"
					liblldb_path = extension_path .. "lldb/lib/liblldb.dylib"
				else
					codelldb_path = extension_path .. "adapter/codelldb"
					liblldb_path = extension_path .. "lldb/lib/liblldb.so"
				end

				-- 3. Register the adapter, pointing to the correct binary and forcing the library.
				dap.adapters.codelldb = {
					type = "server",
					port = "${port}",
					executable = {
						command = codelldb_path,
						args = { "--liblldb", liblldb_path, "--port", "${port}" },
					},
				}
			end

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
		end,
	},

	-----------------------------------------------------------
	-- Nvim-dap-ui: UI for nvim-dap
	-----------------------------------------------------------
	dap_ui = {
		"rcarriga/nvim-dap-ui",
		dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")

			-- 1. Initializes the interface with the default look
			dapui.setup()

			-- 2. Automation: Opens the interface when debugging begins
			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end

			-- 3. Automation: Closes the interface when debugging is complete
			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end
			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end
		end,
	},
}
