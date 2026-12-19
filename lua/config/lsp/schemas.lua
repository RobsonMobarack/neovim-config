local M = {}

-- On Windows the Mason command wrappers can prevent schema downloads.
-- Match nvim-lspconfig's local executable preference before using Mason.
local function schema_command(package_name, module_name, executable)
	if not require("core.platform").is_windows then
		return nil
	end

	return function(dispatchers, config)
		local root = (config or {}).root_dir
		local local_cmd = root and vim.fs.joinpath(root, "node_modules", ".bin", executable)
		if local_cmd and vim.fn.executable(local_cmd) == 1 then
			return vim.lsp.rpc.start({ local_cmd, "--stdio" }, dispatchers)
		end

		local node = vim.fn.exepath("node")
		local entry = vim.fs.joinpath(
			vim.fn.stdpath("data"), "mason", "packages", package_name, "node_modules", module_name, "bin", executable
		)
		if node ~= "" and vim.fn.filereadable(entry) == 1 then
			return vim.lsp.rpc.start({ node, entry, "--stdio" }, dispatchers)
		end

		return vim.lsp.rpc.start({ executable, "--stdio" }, dispatchers)
	end
end

local function compose_root(bufnr, on_dir)
	local path = vim.api.nvim_buf_get_name(bufnr)
	local name = vim.fs.basename(path):gsub("^docker%-", "")
	if name:match("^compose%.ya?ml$") or name:match("^compose%..+%.ya?ml$") then
		on_dir(vim.fs.dirname(path))
	end
end

function M.setup()
	local store = "https://www.schemastore.org/"
	local raw = "https://raw.githubusercontent.com/"
	vim.lsp.config("jsonls", {
		cmd = schema_command("json-lsp", "vscode-langservers-extracted", "vscode-json-language-server"),
		settings = {
			json = {
				validate = { enable = true },
				schemas = {
					{ fileMatch = { "package.json" }, url = store .. "package.json" },
					{ fileMatch = { "tsconfig.json", "tsconfig.*.json" }, url = store .. "tsconfig.json" },
					{
						fileMatch = { "angular.json" },
						url = raw .. "angular/angular-cli/master/packages/angular/cli/lib/config/workspace-schema.json",
					},
					{ fileMatch = { "firebase.json" }, url = raw .. "firebase/firebase-tools/master/schema/firebase-config.json" },
				},
			},
		},
	})

	vim.lsp.config("yamlls", {
		cmd = schema_command("yaml-language-server", "yaml-language-server", "yaml-language-server"),
		settings = {
			yaml = {
				schemaStore = { enable = false, url = "" },
				validate = true,
				hover = true,
				completion = true,
				schemas = {
					[store .. "github-workflow.json"] = { "**/.github/workflows/*.yml", "**/.github/workflows/*.yaml" },
					[raw .. "compose-spec/compose-spec/main/schema/compose-spec.json"] = {
						"**/compose.yaml", "**/compose.yml", "**/compose.*.yaml", "**/compose.*.yml",
						"**/docker-compose.yaml", "**/docker-compose.yml", "**/docker-compose.*.yaml", "**/docker-compose.*.yml",
					},
					kubernetes = {
						"**/k8s/**/*.yaml", "**/k8s/**/*.yml", "**/kubernetes/**/*.yaml", "**/kubernetes/**/*.yml",
						"**/*.k8s.yaml", "**/*.k8s.yml",
					},
				},
			},
		},
	})

	-- Keep the YAML filetype for existing formatters and restrict Compose to its own files.
	vim.lsp.config("docker_compose_language_service", {
		filetypes = { "yaml", "yaml.docker-compose" },
		root_dir = compose_root,
		workspace_required = true,
	})
end

return M
