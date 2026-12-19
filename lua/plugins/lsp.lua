-- Language servers and Java integration.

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
			-- The first setup_dap call owns the adapter options. Register before LspAttach.
			local overrides = {}
			if require("core.platform").is_windows and vim.g.java_dap_integrated_terminal ~= true then
				overrides.console = "internalConsole"
			end
			require("jdtls").setup_dap({
				hotcodereplace = "auto",
				config_overrides = overrides,
			})

			local setup_jdtls = require("config.lsp.java").start_or_attach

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
			enabled = require("config.lsp.lua").enabled,
			-- Keep native LuaLS roots when switching between unrelated projects.
			integrations = { lspconfig = false },
			library = {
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
			local packages = require("config.mason").packages()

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

			require("config.lsp.angular").setup()
			require("config.lsp.schemas").setup()
			require("config.lsp.codebook").setup()
			require("config.lsp.clangd").setup(capabilities)
			require("config.lsp.eslint").setup()
			require("config.lsp.pyright").setup()
			require("config.lsp.rust_analyzer").setup()

			-------------------------------------------------------
			-- Mason LSP Config
			--
			-- Mason:
			--   1. installs missing servers
			--   2. enables only the selected servers
			-------------------------------------------------------
			local mason_lspconfig = safe_require("mason-lspconfig")

			if not mason_lspconfig then
				vim.notify("mason-lspconfig not found", vim.log.levels.ERROR)
				return
			end

			mason_lspconfig.setup({
				ensure_installed = packages.servers,
				automatic_enable = packages.servers,
			})

			-------------------------------------------------------
			-- Mason tools
			-------------------------------------------------------
			local mti = safe_require("mason-tool-installer")

			if mti then
				mti.setup({ ensure_installed = packages.tools })
			end
		end,
	},
}
