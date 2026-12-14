-- Language servers and Java integration.

local platform = require("core.platform")
local IS_WINDOWS = platform.is_windows
local IS_MAC = platform.is_macos
local safe_require = require("core.utils").safe_require

return {
	-----------------------------------------------------------
	-- Nvim-jdtls: Java LSP (nvim-jdtls) configuration with support for
	-- Debug (DAP) & Testing and Lombok
	-----------------------------------------------------------
	jdtls = {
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
	lazydev = {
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
	-- LSP Setup: Mason + New Neovim 0.12 native LSP API
	-----------------------------------------------------------
	lspconfig = {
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
}
