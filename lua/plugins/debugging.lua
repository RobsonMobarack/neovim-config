-- Debug adapters and debugging interface.

return {
	mason_dap = {
		"jay-babu/mason-nvim-dap.nvim",
		dependencies = {
			"mason-org/mason.nvim",
			"mfussenegger/nvim-dap",
		},
		config = function()
			require("config.dap.mason").setup()
		end,
	},

	dap_python = {
		"mfussenegger/nvim-dap-python",
		ft = "python",
		dependencies = {
			"mfussenegger/nvim-dap",
			"rcarriga/nvim-dap-ui",
		},
		config = function()
			require("config.dap.python").setup()
		end,
	},

	osv = {
		"jbyuki/one-small-step-for-vimkind",
		dependencies = { "mfussenegger/nvim-dap" },
		config = function()
			require("config.dap.osv").setup(require("dap"))
		end,
	},

	dap = {
		"mfussenegger/nvim-dap",
		init = function(plugin)
			require("config.dap.python_shutdown").install(plugin.dir)
		end,
		config = function()
			local dap = require("dap")
			require("config.dap.codelldb").setup(dap)
			require("config.dap.cpp").setup(dap)
		end,
	},

	dap_ui = {
		"rcarriga/nvim-dap-ui",
		dependencies = { "mfussenegger/nvim-dap", "nvim-neotest/nvim-nio" },
		config = function()
			require("config.dap.ui").setup(require("dap"))
		end,
	},
}
