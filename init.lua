---------------------------------------------------------------
-- =============== Command tracker ============================
---------------------------------------------------------------
-- require("command_tracker").setup()

-- ============================================================
-- Neovim Configuration File
-- Author: Robson Mobarack
-- GitHub: github.com/RobsonMobarack/neovim-config
-- ============================================================

---------------------------------------------------------------
-- =============== OS Detection ===============================
---------------------------------------------------------------

local platform = require("core.platform")

local OS_NAME = platform.name

local IS_WINDOWS = platform.is_windows
local IS_MAC = platform.is_macos
local IS_LINUX = platform.is_linux

---------------------------------------------------------------
-- ======================== ENV VARS ==========================
---------------------------------------------------------------

-- Forces ESLint 9 to use the old configuration (.eslintrc.json)
-- vim.env.ESLINT_USE_FLAT_CONFIG = "false"

---------------------------------------------------------------
-- =============== Custom Filetype Detection ==================
---------------------------------------------------------------
vim.filetype.add({
	pattern = {
		-- Angular: Ensure template files use the correct Treesitter parser
		[".*%.component%.html"] = "htmlangular",
		[".*/src/app/.*%.html"] = "htmlangular",
	},
})

---------------------------------------------------------------
-- =============== Basic Editor Settings =====================
---------------------------------------------------------------

-- Tabs & indentation behavior
vim.opt.expandtab = true -- Use spaces instead of tabs
vim.opt.tabstop = 2 -- How many spaces a tab counts for
vim.opt.softtabstop = 2 -- Spaces inserted when pressing <Tab>
vim.opt.shiftwidth = 2 -- Indentation width
vim.opt.smarttab = true -- Context-aware tab behavior
vim.opt.autoindent = true -- Maintain indent from previous line
vim.opt.smartindent = true -- Smarter automatic indentation

-- User interface
vim.opt.number = true -- Show line numbers
vim.opt.relativenumber = true -- Relative line numbers for easier movement
vim.opt.mouse = "a" -- Enable mouse support
vim.opt.termguicolors = true -- Enable 24-bit color
vim.opt.signcolumn = "yes" -- Keep the sign column always visible
vim.opt.completeopt = "menuone,noselect" -- Completion behavior
vim.opt.updatetime = 250 -- Faster updates (affects diagnostics)
vim.opt.timeoutlen = 300 -- Shorter keymap timeout for better UX

vim.opt.fileformat = "unix"
vim.opt.fileformats = { "unix", "dos" }

-- Persistent undo
vim.opt.undofile = true

-- Leader keys (for custom shortcuts)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

---------------------------------------------------------------
-- =============== Diagnostics ================================
---------------------------------------------------------------

require("config.diagnostics").setup()

-- block provider
vim.g.loaded_node_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

---------------------------------------------------------------
-- ============== Key Map Configuration =======================
---------------------------------------------------------------

-----------------------------------------------------------
-- Key Bind for One Small Step for Vimkind
-- Specific shortcut for connecting to the Lua debugger (OSV) ignoring the filetype.
-----------------------------------------------------------
-- Starts the OSV server in the current Neovim instance
vim.keymap.set("n", "<leader>ds", function()
	local ok, osv = pcall(require, "osv")
	if ok then
		osv.launch({ port = 8086 })
		vim.notify("The OSV server is running on port 8086. Use another Neovim window to connect.", vim.log.levels.INFO)
	else
		vim.notify("OSV plugin not found.", vim.log.levels.ERROR)
	end
end, { desc = "Lua: Start OSV Server" })

-- Connects to an existing instance
vim.keymap.set("n", "<leader>dl", function()
	require("dap").run({
		type = "nlua",
		request = "attach",
		name = "Attach to running Neovim instance",
	})
end, { desc = "Lua: Attach to OSV" })

-- Global LSP Keymaps
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UseLspConfig", { clear = true }),
	callback = function(ev)
		local opts = { noremap = true, silent = true, buffer = ev.buf }
		vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
		vim.keymap.set("n", "K", function()
			vim.lsp.buf.hover({ border = "rounded" })
		end, opts)
		vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
		vim.keymap.set("n", "<leader>ca", vim.lsp.buf.code_action, opts)
		vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
		vim.keymap.set("n", "<leader>f", function()
			vim.lsp.buf.format({ async = true })
		end, opts)
		vim.keymap.set("i", "<C-k>", function()
			vim.lsp.buf.signature_help({ border = "rounded" })
		end, opts)
		vim.keymap.set("n", "<leader>ih", function()
			local is_enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
			vim.lsp.inlay_hint.enable(not is_enabled, { bufnr = ev.buf })
		end, { noremap = true, silent = true, buffer = ev.buf, desc = "Toggle Inlay Hints" })
	end,
})

-- space + s saves the file
vim.keymap.set("n", "<leader>s", ":write<CR>", { silent = true })

-- space + h to clear search highlight
vim.keymap.set("n", "<leader>h", ":noh<CR>", { silent = true })

-- Shortcut to run/debug the current Java class (requires nvim-dap configured in jdtls)
vim.keymap.set("n", "<leader>dr", function()
	local dap = require("dap")
	-- Attempts to continue an existing session or start a new one (runs the main method)
	dap.continue()
end, { desc = "Java: Run/Debug Main Class" })

-- Shortcut to terminate the Java debug session
vim.keymap.set("n", "<leader>dq", function()
	require("dap").terminate()
	require("dap").repl.close()
	require("dapui").close()
end, { desc = "Java: Terminate Debug/App" })

-- Forces the sending of the Hot Code Replace command to the JVM via DAP.
vim.keymap.set("n", "<leader>jh", function()
	local session = require("dap").session()
	if session then
		session:request("redefineClasses", nil, function(err)
			if err then
				vim.notify("Error in HCR: " .. vim.inspect(err), vim.log.levels.ERROR)
			else
				vim.notify("Hot Code Replace injected successfully!", vim.log.levels.INFO)
			end
		end)
	else
		vim.notify("No active debug sessions.", vim.log.levels.WARN)
	end
end, { desc = "Java: Force Hot Code Replace (HCR)" })

-- Force incremental compilation of the current file (Manual trigger for HotSwap)
vim.keymap.set(
	"n",
	"<leader>jb",
	"<Cmd>lua require('jdtls').compile('incremental')<CR>",
	{ desc = "Java: Build/Compile Incremental (Trigger HCR)" }
)

vim.keymap.set("n", "<leader>dt", function()
	require("dapui").toggle()
end, { desc = "Debug: Toggle UI" })

-- ==========================================
-- Advanced Debug Navigation (nvim-dap)
-- ==========================================

-- Breakpoint Management
vim.keymap.set("n", "<leader>db", function()
	require("dap").toggle_breakpoint()
end, { desc = "Debug: Toggle Breakpoint" })
vim.keymap.set("n", "<leader>dB", function()
	require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { desc = "Debug: Conditional Breakpoint" })
vim.keymap.set("n", "<leader>dx", function()
	require("dap").clear_breakpoints()
end, { desc = "Debug: Clear all Breakpoints" })

-- Flow Controls (You can use the F keys or the Leader key)
vim.keymap.set("n", "<F9>", function()
	require("dap").continue()
end, { desc = "Debug: Start/Continue" })
vim.keymap.set("n", "<leader>dc", function()
	require("dap").continue()
end, { desc = "Debug: Start/Continue" })

vim.keymap.set("n", "<F10>", function()
	require("dap").step_over()
end, { desc = "Debug: Step Over" })
vim.keymap.set("n", "<leader>do", function()
	require("dap").step_over()
end, { desc = "Debug: Step Over" })

vim.keymap.set("n", "<F11>", function()
	require("dap").step_into()
end, { desc = "Debug: Step Into" })
vim.keymap.set("n", "<leader>di", function()
	require("dap").step_into()
end, { desc = "Debug: Step Into" })

vim.keymap.set("n", "<F12>", function()
	require("dap").step_out()
end, { desc = "Debug: Step Out" })
vim.keymap.set("n", "<leader>du", function()
	require("dap").step_out()
end, { desc = "Debug: Step Out (Up)" })

-- ==========================================
-- Tmux
-- ==========================================

-- Navigate between nvim and tmux
if not IS_WINDOWS then
	vim.keymap.set("n", "<C-k>", ":wincmd k<CR>")
	vim.keymap.set("n", "<C-j>", ":wincmd j<CR>")
	vim.keymap.set("n", "<C-h>", ":wincmd h<CR>")
	vim.keymap.set("n", "<C-l>", ":wincmd l<CR>")
end

---------------------------------------------------------------
-- =============== Lazy.nvim Bootstrap ========================
---------------------------------------------------------------

local lazypath = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "lazy.nvim")

if not vim.uv.fs_stat(lazypath) then
	if vim.fn.executable("git") ~= 1 then
		error("Git is required to bootstrap lazy.nvim")
	end

	local repo = "https://github.com/folke/lazy.nvim.git"

	local result = vim.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		repo,
		lazypath,
	}, {
		text = true,
	}):wait()

	if result.code ~= 0 then
		error("Failed to bootstrap lazy.nvim:\n" .. (result.stderr or "Unknown error"))
	end
end

vim.opt.rtp:prepend(lazypath)

---------------------------------------------------------------
-- =============== Helper: Safe Require =======================
---------------------------------------------------------------

--- Tries to require a Lua module safely.
--- Returns nil if it fails instead of throwing an error.
local function safe_require(name)
	local ok, mod = pcall(require, name)
	if not ok then
		return nil
	end
	return mod
end

---------------------------------------------------------------
-- =============== Native Treesitter (Nvim 0.12+) =============
---------------------------------------------------------------

-- Enables Treesitter-based highlighting and indentation globally
vim.opt.syntax = "off" -- Disables legacy regex-based syntax in Vim
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldenable = false -- Prevents files from opening completely collapsed

---------------------------------------------------------------
-- =============== Lazy Plugin Setup ==========================
---------------------------------------------------------------

require("lazy").setup({
	rocks = { enabled = false },
	spec = {
		-----------------------------------------------------------
		-- Snacks.nvim: Utility library used by several plugins
		-----------------------------------------------------------
		{
			"folke/snacks.nvim",
			lazy = false,
			priority = 1000,
			opts = {},
		},
		-----------------------------------------------------------
		-- Mason-nvim-dap: Bridge between Mason and nvim-dap
		-----------------------------------------------------------
		{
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
		{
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
		{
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
		-- Avante.nvim
		-----------------------------------------------------------
		{
			-- "yetone/avante.nvim",
			"RobsonMobarack/avante.nvim",

			-- if you want to build from source then do `make BUILD_FROM_SOURCE=true`
			-- ⚠️ must add this setting! ! !
			build = vim.fn.has("win32") ~= 0
					and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource false"
				or "make",

			-- build = vim.fn.has("win32") ~= 0
			-- 		and "powershell -ExecutionPolicy Bypass -File Build.ps1 -BuildFromSource true"
			-- 	or "make",

			event = "VeryLazy",
			version = false, -- Never set this value to "*"! Never!
			---@module 'avante'
			---@type avante.Config
			opts = {
				windows = {
					sidebar_header = {
						include_model = true,
					},
				},
				-- add any opts here
				-- this file can contain specific instructions for your project
				instructions_file = "avante.md",
				provider = "gemini",
				providers = {
					openrouter = {
						__inherited_from = "openai",
						endpoint = "https://openrouter.ai/api/v1",
						api_key_name = "OPENROUTER_API_KEY",
						model = "nvidia/nemotron-3-nano-30b-a3b:free",
					},
					gemini = {
						api_key_name = "GEMINI_API_KEY",
						endpoint = "https://generativelanguage.googleapis.com/v1beta/models",
						model = "gemini-3.6-flash",
						temperature = 0,
						max_tokens = 4096,
					},
					groq_refactor = {
						__inherited_from = "openai",
						api_key_name = "GROQ_API_KEY",
						endpoint = "https://api.groq.com/openai/v1",
						model = "llama-3.3-70b-versatile",
						max_tokens = 4096,
					},
					groq_context = {
						__inherited_from = "openai",
						api_key_name = "GROQ_API_KEY",
						endpoint = "https://api.groq.com/openai/v1",
						model = "meta-llama/llama-4-scout-17b-16e-instruct",
						max_tokens = 4096,
					},
				},
			},
			dependencies = {
				"nvim-lua/plenary.nvim",
				"MunifTanjim/nui.nvim",
				--- The below dependencies are optional,
				"nvim-mini/mini.pick", -- for file_selector provider mini.pick
				"nvim-telescope/telescope.nvim", -- for file_selector provider telescope
				"hrsh7th/nvim-cmp", -- autocompletion for avante commands and mentions
				"ibhagwan/fzf-lua", -- for file_selector provider fzf
				"stevearc/dressing.nvim", -- for input provider dressing
				"folke/snacks.nvim", -- for input provider snacks
				"nvim-tree/nvim-web-devicons", -- or echasnovski/mini.icons
				{
					-- support for image pasting
					"HakonHarnes/img-clip.nvim",

					event = "VeryLazy",
					opts = {

						-- recommended settings
						default = {
							embed_image_as_base64 = false,

							prompt_for_file_name = false,
							drag_and_drop = {

								insert_mode = true,
							},
							-- required for Windows users
							use_absolute_path = true,
						},
					},
				},
				{
					-- Make sure to set this up properly if you have lazy=true
					"MeanderingProgrammer/render-markdown.nvim",
					opts = {

						file_types = { "markdown", "Avante" },
						latex = { enabled = false },
					},
					ft = { "markdown", "Avante" },
				},
			},
		},

		-----------------------------------------------------------
		-- Nvim-jdtls: Java LSP (nvim-jdtls) configuration with support for
		-- Debug (DAP) & Testing and Lombok
		-----------------------------------------------------------
		{
			"mfussenegger/nvim-jdtls",
			ft = "java",
			dependencies = {
				"mfussenegger/nvim-dap",
				"mason-org/mason.nvim",
			},
			config = function()
				local function setup_jdtls()
					-- 1. Function to locate JDTLS installation directory via PATH
					local function get_jdtls_home()
						-- Try native Neovim function first
						local executable = vim.fn.exepath("jdtls")

						-- Fallback: If exepath fails, try to force query the system (Windows specific)
						if executable == "" and IS_WINDOWS then
							executable = vim.fn.system("where.exe jdtls"):gsub("\n", ""):gsub("\r", "")
							if vim.fn.filereadable(executable) == 0 then
								executable = ""
							end
						end

						if executable == "" then
							return nil
						end

						-- Normalize slashes to forward slashes (/) to avoid Windows backslash hell
						executable = vim.fs.normalize(executable)

						-- Windows-specific logic
						if IS_WINDOWS then
							-- Scoop Installation Handling
							-- Convert: .../scoop/shims/jdtls.exe -> .../scoop/apps/jdtls/current
							if executable:match("/shims/") then
								return executable:gsub("/shims/.*", "/apps/jdtls/current")
							end
							-- Manual/Other Windows installs: Assume standard structure (bin/.. -> root)
							return vim.fn.fnamemodify(executable, ":h:h")
						end

						-- Linux/macOS logic
						local resolved_path = vim.uv.fs_realpath(executable)
						if resolved_path then
							return vim.fn.fnamemodify(resolved_path, ":h:h")
						end

						return nil
					end

					local jdtls_home = get_jdtls_home()

					-- Safety check
					if not jdtls_home or vim.fn.isdirectory(jdtls_home) == 0 then
						vim.notify(
							"JDTLS not found in PATH. Location detected: " .. (jdtls_home or "nil"),
							vim.log.levels.ERROR
						)
						return
					end

					-- 2. Helper to retrieve extension paths DIRECTLY from filesystem
					local function get_mason_pkg_path(pkg_name)
						local package_path = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", pkg_name)

						if vim.fn.isdirectory(package_path) == 1 then
							return package_path
						end

						return nil
					end

					-- 3. Determine OS Configuration Directory Name
					local config_dir_name = ""
					if IS_MAC then
						config_dir_name = "config_mac"
					elseif IS_WINDOWS then
						config_dir_name = "config_win"
					else
						config_dir_name = "config_linux"
					end

					-- 4. Locate Launcher JAR and Lombok
					local launcher_jar = vim.fn.glob(jdtls_home .. "/plugins/org.eclipse.equinox.launcher_*.jar")
					if launcher_jar == "" then
						launcher_jar = vim.fn.glob(jdtls_home .. "/org.eclipse.equinox.launcher_*.jar")
					end

					if launcher_jar == "" then
						vim.notify(
							"JDTLS Launcher JAR not found in detected path: " .. jdtls_home,
							vim.log.levels.ERROR
						)
						return
					end

					-- =========================================================
					-- Lombok Setup (Cross-platform & Public Repo Friendly)
					-- =========================================================
					local function find_lombok_jar()
						-- 1. Try to search in the user's local Maven repository (.m2)
						-- The '~' is correctly resolved to C:\Users\User or /home/user
						local m2_lombok_dir = vim.fn.expand("~/.m2/repository/org/projectlombok/lombok")
						-- Search for .jar files inside version folders (e.g., 1.18.44/lombok-1.18.44.jar)
						local m2_jars = vim.fn.glob(m2_lombok_dir .. "/*/*.jar", true, true)

						if m2_jars and #m2_jars > 0 then
							-- Return the last one in the list (usually the latest version if there are multiple)
							return m2_jars[#m2_jars]
						end

						-- 2. Fallback: Check if the user who cloned the repo installed via Mason
						local lombok_mason_path = get_mason_pkg_path("lombok-nightly")
						if lombok_mason_path and vim.fn.filereadable(lombok_mason_path .. "/lombok.jar") == 1 then
							return lombok_mason_path .. "/lombok.jar"
						end

						return nil
					end

					local lombok_jar_path = find_lombok_jar()
					local lombok_arg = ""
					if lombok_jar_path then
						lombok_arg = "-javaagent:" .. lombok_jar_path
					else
						-- Optional log in case the user doesn't have Lombok in any of the locations
						vim.notify("JDTLS: Lombok JAR not found in .m2 or Mason.", vim.log.levels.WARN)
					end

					-- 5. Workspace Directory Setup
					-- 5. Workspace Directory Setup
					local root_markers = {
						{
							".git",
							"mvnw",
							"gradlew",
							"pom.xml",
							"build.gradle",
							"build.gradle.kts",
							"settings.gradle",
							"settings.gradle.kts",
						},
					}

					local root_dir = vim.fs.root(0, root_markers) or vim.fs.dirname(vim.api.nvim_buf_get_name(0))

					if not root_dir or root_dir == "" then
						return
					end

					root_dir = vim.fs.normalize(vim.uv.fs_realpath(root_dir) or root_dir)

					local project_name = vim.fs.basename(root_dir)
					local project_hash = vim.fn.sha256(root_dir):sub(1, 16)

					local workspace_dir = vim.fs.joinpath(
						vim.fn.stdpath("data"),
						"site",
						"java",
						"workspace-root",
						project_name .. "-" .. project_hash
					)

					vim.fn.mkdir(workspace_dir, "p")

					-- 6. Load Debug and Test Bundles

					local bundles = {}

					-----------------------------------------------------------
					-- Java Debug Adapter
					-----------------------------------------------------------

					local java_debug_path = get_mason_pkg_path("java-debug-adapter")

					if java_debug_path then
						local pattern = vim.fs.joinpath(
							java_debug_path,
							"extension",
							"server",
							"com.microsoft.java.debug.plugin-*.jar"
						)

						local debug_bundles = vim.fn.glob(pattern, true, true)

						vim.list_extend(bundles, debug_bundles)
					end

					-----------------------------------------------------------
					-- Java Test
					-----------------------------------------------------------

					local java_test_path = get_mason_pkg_path("java-test")

					if java_test_path then
						local pattern = vim.fs.joinpath(java_test_path, "extension", "server", "*.jar")

						local test_bundles = vim.fn.glob(pattern, true, true)

						local excluded_bundles = {
							["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true,
							["jacocoagent.jar"] = true,
						}

						for _, jar_path in ipairs(test_bundles) do
							local filename = vim.fs.basename(jar_path)

							if not excluded_bundles[filename] then
								table.insert(bundles, jar_path)
							end
						end
					end

					-- 7. JDTLS Configuration Table
					local config = {
						cmd = {
							"java",
							"-Declipse.application=org.eclipse.jdt.ls.core.id1",
							"-Dosgi.bundles.defaultStartLevel=4",
							"-Declipse.product=org.eclipse.jdt.ls.core.product",
							"-Dlog.protocol=true",
							"-Dlog.level=ALL",
							"-Xmx1g",
							"--add-modules=ALL-SYSTEM",
							"--add-opens",
							"java.base/java.util=ALL-UNNAMED",
							"--add-opens",
							"java.base/java.lang=ALL-UNNAMED",
							lombok_arg,
							"-jar",
							launcher_jar,
							"-configuration",
							jdtls_home .. "/" .. config_dir_name,
							"-data",
							workspace_dir,
						},

						root_dir = root_dir,

						init_options = { bundles = bundles },

						settings = {
							java = {
								autobuild = { enabled = true },
								errors = { incompleteClasspath = { severity = "warning" } },
							},
						},

						on_attach = function(client, bufnr)
							if client.name == "jdtls" then
								require("jdtls").setup_dap({ hotcodereplace = "auto" })
								require("jdtls.dap").setup_dap_main_class_configs()
							end

							-- Java-specific Keymaps
							local opts = { noremap = true, silent = true, buffer = bufnr }
							vim.keymap.set("n", "<leader>jo", "<Cmd>lua require'jdtls'.organize_imports()<CR>", opts)
							vim.keymap.set("n", "<leader>jt", "<Cmd>lua require'jdtls'.test_class()<CR>", opts)
							vim.keymap.set("n", "<leader>jn", "<Cmd>lua require'jdtls'.test_nearest_method()<CR>", opts)
						end,
					}

					require("jdtls").start_or_attach(config)
				end

				setup_jdtls()

				vim.api.nvim_create_autocmd("FileType", {
					pattern = "java",
					callback = setup_jdtls,
				})
			end,
		},

		-----------------------------------------------------------
		-- Lazydev: Configures LuaLS for editing your Neovim config by lazily updating your workspace libraries
		-----------------------------------------------------------
		{
			"folke/lazydev.nvim",
			ft = "lua", -- only load on lua files
			dependencies = {
				-- Manages libuv types for Neovim.
				{ "Bilal2453/luvit-meta", lazy = true },
			},
			opts = {
				library = {
					-- See the configuration section for more details
					-- Load luvit types when the `vim.uv` word is found
					{ path = "luvit-meta/library", words = { "vim%.uv" } },
				},
			},
		},

		-----------------------------------------------------------
		-- Nvim-dap: Configuration to work with C and C++
		-----------------------------------------------------------
		{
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
		{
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

		-----------------------------------------------------------
		-- LuaSnip & Snippets
		-----------------------------------------------------------
		{
			"L3MON4D3/LuaSnip",
			version = "v2.*",
			build = "make install_jsregexp",
			dependencies = {
				"rafamadriz/friendly-snippets", -- LuaSnip needs it to read JSON files
			},
			config = function()
				-- LuaSnip is responsible for loading itself
				require("luasnip.loaders.from_vscode").lazy_load()
			end,
		},

		-----------------------------------------------------------
		-- Blink.cmp: Completion plugin with support for LSPs, cmdline, signature help, and snippets
		-----------------------------------------------------------
		{
			"saghen/blink.cmp",
			version = "v1.*",
			dependencies = {
				"L3MON4D3/LuaSnip",
			},
			opts = {
				-- Manual mapping to have nvim-cmp behavior
				keymap = {
					["<CR>"] = { "accept", "fallback" },
					["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
					["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
				},

				snippets = { preset = "luasnip" },

				completion = {
					-- preselect = false ensures nothing is chosen automatically
					-- auto_insert = false ensures Tab doesn't change the text in the file while navigating
					list = { selection = { preselect = false, auto_insert = false } },
					menu = { border = "rounded" },
					documentation = { window = { border = "rounded" }, auto_show = true },
				},

				sources = {
					-- add lazydev to your completion providers
					default = { "lazydev", "lsp", "path", "snippets", "buffer" },
					providers = {
						lazydev = {
							name = "LazyDev",
							module = "lazydev.integrations.blink",
							-- make lazydev completions top priority (see `:h blink.cmp`)
							score_offset = 100,
						},
					},
				},
			},
		},

		-----------------------------------------------------------
		-- Autopairs: To close brackets, quotes, etc. automatically
		-----------------------------------------------------------
		{
			"windwp/nvim-autopairs",
			event = "InsertEnter",
			config = true,
		},

		-----------------------------------------------------------
		-- Neogen: Document generator via Treesitter
		-----------------------------------------------------------
		{
			"danymat/neogen",
			config = function()
				require("neogen").setup({
					enabled = true,
					languages = {
						-- Specific configuration for Java/JS/TS (Docstrings)
						java = { template = { annotation_convention = "javadoc" } },
						typescript = { template = { annotation_convention = "jsdoc" } },
						javascript = { template = { annotation_convention = "jsdoc" } },
					},
				})
			end,
			keys = {
				{
					"<leader>nf",
					function()
						require("neogen").generate()
					end,
					desc = "Generate Docstring (Function/Class)",
				},
			},
		},

		-----------------------------------------------------------
		-- Colorscheme: Gruvbox
		-----------------------------------------------------------
		{
			"ellisonleao/gruvbox.nvim",
			priority = 1000,
			config = function()
				require("gruvbox").setup({
					terminal_colors = true, -- add neovim terminal colors
					undercurl = true,
					underline = true,
					bold = true,
					italic = {
						strings = true,
						emphasis = true,
						comments = true,
						operators = false,
						folds = true,
					},
					strikethrough = true,
					invert_selection = false,
					invert_signs = false,
					invert_tabline = false,
					inverse = true, -- invert background for search, diffs, statuslines and errors
					contrast = "", -- can be "hard", "soft" or empty string
				})
				vim.cmd.colorscheme("gruvbox")
			end,
		},

		-----------------------------------------------------------
		-- transparent.nvim
		-----------------------------------------------------------
		{
			"xiyaowong/transparent.nvim",
			lazy = false,
			config = function()
				-- Optional, you don't have to run setup.
				require("transparent").setup({
					-- table: default groups
					groups = {
						"Normal",
						"NormalNC",
						"Comment",
						"Constant",
						"Special",
						"Identifier",
						"Statement",
						"PreProc",
						"Type",
						"Underlined",
						"Todo",
						"String",
						"Function",
						"Conditional",
						"Repeat",
						"Operator",
						"Structure",
						"LineNr",
						"NonText",
						"SignColumn",
						"CursorLine",
						"CursorLineNr",
						"StatusLine",
						"StatusLineNC",
						"EndOfBuffer",
					},
					-- table: additional groups that should be cleared
					extra_groups = {},
					-- table: groups you don't want to clear
					exclude_groups = {},
					-- function: code to be executed after highlight groups are cleared
					-- Also the user event "TransparentClear" will be triggered
					on_clear = function() end,
				})
			end,
		},

		-----------------------------------------------------------
		-- nvim-lsp-file-operations setup (must be loaded before neo-tree)
		-----------------------------------------------------------
		{
			"antosha417/nvim-lsp-file-operations",
			dependencies = {
				"nvim-lua/plenary.nvim",
			},
			config = function()
				require("lsp-file-operations").setup()
			end,
		},
		-----------------------------------------------------------
		-- nvim-neo-tree setup
		-----------------------------------------------------------
		{
			"nvim-neo-tree/neo-tree.nvim",
			branch = "v3.x",
			dependencies = {
				"nvim-lua/plenary.nvim",
				"MunifTanjim/nui.nvim",
				"nvim-tree/nvim-web-devicons",
				"antosha417/nvim-lsp-file-operations",
			},
			config = function()
				require("neo-tree").setup({
					close_if_last_window = true,
					popup_border_style = "rounded",
					enable_git_status = true,
					enable_diagnostics = true,

					window = {
						position = "left",
						width = 35,
						mappings = {
							["<space>"] = "none",
						},
					},

					filesystem = {
						follow_current_file = { enabled = true },
						group_empty_dirs = true,
						hijack_netrw_behavior = "open_default",
					},
				})

				-- Neo-tree Keymaps
				vim.keymap.set("n", "<leader>ee", "<Cmd>Neotree show toggle<CR>", { desc = "Toggle Neo-tree" })
				vim.keymap.set(
					"n",
					"<leader>ef",
					"<Cmd>Neotree reveal toggle<CR>",
					{ desc = "Reveal current file in Neo-tree" }
				)
				vim.keymap.set("n", "<leader>ec", "<Cmd>Neotree close<CR>", { desc = "Close file explorer" })
				vim.keymap.set("n", "<leader>er", "<Cmd>Neotree refresh<CR>", { desc = "Refresh file explorer" })
				vim.keymap.set("n", "<leader>eh", "<Cmd>wincmd h<CR>", { desc = "Focus Neo-tree window" })
				vim.keymap.set("n", "<leader>el", "<Cmd>wincmd l<CR>", { desc = "Focus editor window" })
				vim.keymap.set(
					"n",
					"<leader>ed",
					"<Cmd>Neotree dir=%:p:h<CR>",
					{ desc = "Open Neo-tree in current directory" }
				)
				vim.keymap.set(
					"n",
					"<leader>eo",
					"<Cmd>Neotree float toggle<CR>",
					{ desc = "Toggle floating Neo-tree window" }
				)
			end,
		},
		{
			"s1n7ax/nvim-window-picker",
			version = "2.*",
			config = function()
				require("window-picker").setup({
					filter_rules = {
						include_current_win = false,
						autoselect_one = true,
						bo = {
							filetype = { "neo-tree", "neo-tree-popup", "notify" },
							buftype = { "terminal", "quickfix" },
						},
					},
				})
			end,
		},

		-----------------------------------------------------------
		-- none-ls (null-ls) setup
		-----------------------------------------------------------
		{
			"nvimtools/none-ls.nvim",
			dependencies = {
				"nvim-lua/plenary.nvim",
				"nvimtools/none-ls-extras.nvim",
			},
			config = function()
				local ok, null_ls = pcall(require, "null-ls")
				if not ok then
					vim.notify("none-ls (null-ls) not found", vim.log.levels.ERROR)
					return
				end

				local function try_require(name)
					local ok_req, mod = pcall(require, name)
					return ok_req and mod or nil
				end

				local extras_prettier = try_require("none-ls.formatting.prettierd")
				local formatting = null_ls.builtins.formatting

				local sources = {
					(extras_prettier or formatting.prettierd or formatting.prettier).with({
						disabled_filetypes = { "markdown", "md" },
					}),
					formatting.stylua,
				}

				local augroup = vim.api.nvim_create_augroup("LspFormatting", {})

				null_ls.setup({
					debug = false,
					sources = sources,
					on_attach = function(client, bufnr)
						if client:supports_method("textDocument/formatting") then
							vim.api.nvim_clear_autocmds({ group = augroup, buffer = bufnr })
							vim.api.nvim_create_autocmd("BufWritePre", {
								group = augroup,
								buffer = bufnr,
								callback = function()
									vim.lsp.buf.format({
										filter = function(c)
											return c.name == "null-ls" or c.name == "none-ls"
										end,
										bufnr = bufnr,
									})
								end,
							})
						end
					end,
				})
			end,
		},

		-----------------------------------------------------------
		-- Trouble.nvim setup
		-----------------------------------------------------------
		{
			"folke/trouble.nvim",
			opts = {},
			cmd = "Trouble",
			keys = {
				{ "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
				{
					"<leader>xb",
					"<cmd>Trouble diagnostics toggle focus=false filter.buf=0<cr>",
					desc = "Buffer Diagnostics (Trouble)",
				},
				{ "<leader>cs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols (Trouble)" },
				{
					"<leader>cl",
					"<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
					desc = "LSP Definitions / references (Trouble)",
				},
				{
					"<leader>xl",
					"<cmd>Trouble loclist toggle<cr>",
					desc = "Location List (Trouble)",
				},
				{
					"<leader>xq",
					"<cmd>Trouble qflist toggle<cr>",
					desc = "Quickfix List (Trouble)",
				},
				{
					"<leader>xe",
					"<cmd>Trouble diagnostics toggle filter.severity=vim.diagnostic.severity.ERROR<cr>",
					desc = "Errors (Trouble)",
				},
				{
					"<leader>xs",
					"<cmd>DiagnosticSummary<cr>",
					desc = "Diagnostic Summary",
				},
			},
		},

		-----------------------------------------------------------
		-- Indent-blankline.nvim setup
		-----------------------------------------------------------
		{
			"lukas-reineke/indent-blankline.nvim",
			main = "ibl",
			opts = {},
		},

		-----------------------------------------------------------
		-- Neogit setup
		-----------------------------------------------------------
		{
			"NeogitOrg/neogit",
			dependencies = {
				"nvim-lua/plenary.nvim",
				"sindrets/diffview.nvim",
				"nvim-telescope/telescope.nvim",
			},
		},

		-----------------------------------------------------------
		-- Comment-nvim setup
		-----------------------------------------------------------
		{
			"numToStr/Comment.nvim",
			opts = { padding = true },
			mappings = { basic = true, extra = true },
		},

		-----------------------------------------------------------
		-- LSP Setup: Mason + New Neovim 0.12 native LSP API
		-----------------------------------------------------------
		{
			"neovim/nvim-lspconfig",
			event = { "BufReadPre", "BufNewFile" },
			dependencies = {
				{
					"mason-org/mason.nvim",
					opts = {},
				},
				"mason-org/mason-lspconfig.nvim",
				"WhoIsSethDaniel/mason-tool-installer.nvim",
			},

			config = function()
				-------------------------------------------------------
				-- LSP servers
				-------------------------------------------------------
				local servers = {
					"lua_ls",
					"ts_ls",
					"pyright",
					"gopls",
					"html",
					"cssls",
					"cssmodules_ls",
					"emmet_ls",
					"bashls",
					"cmake",
					"clangd",
					"dockerls",
					"docker_compose_language_service",
					"jsonls",
					"yamlls",
					"eslint",
					"angularls",
					"codebook",
				}

				-------------------------------------------------------
				-- Capabilities
				-------------------------------------------------------
				local capabilities = vim.lsp.protocol.make_client_capabilities()

				local ok_blink, blink = pcall(require, "blink.cmp")

				if ok_blink then
					capabilities = blink.get_lsp_capabilities(capabilities)
				end

				-------------------------------------------------------
				-- Global LSP configuration
				-------------------------------------------------------
				vim.lsp.config("*", {
					capabilities = capabilities,
				})

				-------------------------------------------------------
				-- Codebook LSP configuration
				-------------------------------------------------------
				vim.lsp.config("codebook", {
					filetypes = {
						"markdown",
						"text",
						"javascript",
						"javascriptreact",
						"typescript",
						"typescriptreact",
						"json",
						"yaml",
						"html",
						"css",
						"lua",
					},

					init_options = {
						logLevel = "warn",
						checkWhileTyping = false,
						diagnosticSeverity = "information",
					},
				})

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

				-------------------------------------------------------
				-- ESLint customization
				-------------------------------------------------------
				vim.lsp.config("eslint", {
					on_attach = function(client, bufnr)
						client.server_capabilities.documentFormattingProvider = true
					end,

					root_markers = {
						".git",
						"package.json",
						"tsconfig.json",
						"jsconfig.json",
						"pom.xml",
						"build.gradle",
						"mvnw",
						"gradlew",
						"pyproject.toml",
						"setup.py",
						"requirements.txt",
						"go.mod",
						"go.work",
						"compile_commands.json",
						"Makefile",
						"Cargo.toml",
						"composer.json",
						"angular.json",
						"nx.json",
						"turbo.json",
						"lerna.json",
					},
				})

				-------------------------------------------------------
				-- Mason LSP Config
				--
				-- Mason:
				--   1. installs missing servers
				--   2. automatically enables installed servers
				-------------------------------------------------------
				local mason_lspconfig = safe_require("mason-lspconfig")

				if not mason_lspconfig then
					vim.notify("mason-lspconfig not found", vim.log.levels.ERROR)
					return
				end

				mason_lspconfig.setup({
					ensure_installed = servers,
					automatic_enable = servers,
				})

				-------------------------------------------------------
				-- Mason tools
				-------------------------------------------------------
				local mti = safe_require("mason-tool-installer")

				if mti then
					mti.setup({
						ensure_installed = {
							"gotestsum",
							"eslint_d",
							"prettier",
							"prettierd",
							"stylua",
							"cspell",
							"java-debug-adapter",
							"java-test",
							"codelldb",
							"debugpy",
							"bash-debug-adapter",
						},
					})
				end
			end,
		},

		-----------------------------------------------------------
		-- Telescope: fuzzy finder for files and symbols
		-----------------------------------------------------------
		{
			"nvim-telescope/telescope.nvim",
			tag = "0.1.8",
			dependencies = { "nvim-lua/plenary.nvim" },
			config = function()
				local builtin = require("telescope.builtin")
				require("telescope").setup({
					defaults = { file_ignore_patterns = { "node_modules", "%.git/" } },
				})
				vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope: Find files" })
				vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope: Live grep" })
				vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Telescope: List buffers" })
				vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "Telescope: Help tags" })
				vim.keymap.set("n", "<leader>fs", builtin.lsp_document_symbols, { desc = "Find Symbols" })
			end,
		},

		-----------------------------------------------------------
		-- Treesitter: syntax highlighting and parsing
		-----------------------------------------------------------
		{
			"nvim-treesitter/nvim-treesitter",
			lazy = false, -- The new nvim-treesitter does not support lazy loading
			build = ":TSUpdate",
			config = function()
				-- 1. Parser installation (Replaces ensure_installed)
				local parsers = {
					"lua",
					"vim",
					"vimdoc",
					"bash",
					"html",
					"angular",
					"typescript",
					"javascript",
					"css",
					"scss",
					"json",
					"yaml",
					"go",
					"python",
					"cpp",
					"c",
					"sql",
					"markdown",
					"markdown_inline",
					"java",
				}

				-- It is safe to call this function at initialization; it acts as a no-op if the parsers are already present.
				require("nvim-treesitter").install(parsers)

				-- 2. Highlight and Indentation Settings
				vim.api.nvim_create_autocmd("FileType", {
					pattern = "*",
					callback = function(args)
						local buf = args.buf

						-- Logic for disabling files > 100KB
						local max_filesize = 100 * 1024
						local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
						if ok and stats and stats.size > max_filesize then
							return -- Exit Treesitter without starting it to save performance
						end

						-- Starts native highlighting (Replaces highlight = { enable = true })
						pcall(vim.treesitter.start, buf)

						-- Starts indentation based on treesitter (Replaces indent = { enable = true })
						vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
					end,
				})
			end,
		},
	},
	checker = { enabled = true },
	git = {
		timeout = 600, -- Your custom timeout
	},
})

---------------------------------------------------------------
-- =============== Compile & Run C (Cross-Platform) ===========
---------------------------------------------------------------

vim.keymap.set("n", "<F5>", function()
	-- Save file
	vim.cmd("w")

	-- Get file name and output name (without extension)
	local file = vim.fn.expand("%")
	local output = vim.fn.expand("%:r")

	-- Build the command based on the OS
	local cmd = ""
	if IS_WINDOWS then
		-- Windows: using gcc and && for chaining, executing .exe
		cmd = string.format('!gcc -g %s -o %s && "./%s"', file, output, output)
	else
		-- Linux/macOS: using gcc and &&, executing ./output
		cmd = string.format("!gcc -g %s -o %s && ./%s", file, output, output)
	end

	-- Execute the command
	vim.cmd(cmd)
end, { noremap = true, silent = false, desc = "Compile & run C (Auto-detect OS)" })

---------------------------------------------------------------
-- =============== UI Overrides (Force Borders) ===============
---------------------------------------------------------------

-- Force edges on Hover (Shift+K) and Signature Help
local _border = "rounded"

-- 2. Hack to ensure borders in windows that use the standard open_floating_preview API
-- This addresses cases where plugins use the LSP utility function directly.
local orig_util_open_floating_preview = vim.lsp.util.open_floating_preview
function vim.lsp.util.open_floating_preview(contents, syntax, opts, ...)
	opts = opts or {}
	opts.border = opts.border or _border
	return orig_util_open_floating_preview(contents, syntax, opts, ...)
end

-- ========================== End of File ========================
