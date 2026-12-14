-- Git interface.

return {
	-----------------------------------------------------------
	-- Neogit setup
	-----------------------------------------------------------
	neogit = {
		"NeogitOrg/neogit",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"sindrets/diffview.nvim",
			"nvim-telescope/telescope.nvim",
		},
	},
}
