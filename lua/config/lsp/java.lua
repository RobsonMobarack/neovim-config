-- Start JDTLS for the current Java buffer.
local runtime = require("config.lsp.jdtls_runtime")
local M = {}

local function get_mason_pkg_path(pkg_name)
	local package_path = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", pkg_name)

	if vim.fn.isdirectory(package_path) == 1 then
		return package_path
	end

	return nil
end

local function extension_bundles()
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

	return bundles
end

function M.start_or_attach()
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

	local command, err = runtime.command(workspace_dir)
	if not command then
		vim.notify(err, vim.log.levels.ERROR)
		return
	end
	vim.fn.mkdir(workspace_dir, "p")

	local config = {
		cmd = command,
		root_dir = root_dir,
		init_options = { bundles = extension_bundles() },

		settings = {
			java = {
				autobuild = { enabled = true },
				errors = { incompleteClasspath = { severity = "warning" } },
			},
		},

		on_attach = function(client, bufnr)
			if client.name == "jdtls" then
				require("config.dap.keymaps").attach_java(bufnr)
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

return M
