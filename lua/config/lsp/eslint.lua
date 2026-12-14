-- eslint language server configuration.

local M = {}

function M.setup()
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
end

return M
