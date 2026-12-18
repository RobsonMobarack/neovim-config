-- Start JDTLS for the current Java buffer.
local runtime = require("config.lsp.jdtls_runtime")
local bundles = require("config.lsp.jdtls_bundles")
local M = {}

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

	bundles.configure(config)
	require("jdtls").start_or_attach(config)
end

return M
