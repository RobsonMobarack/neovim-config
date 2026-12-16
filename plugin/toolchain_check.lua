vim.api.nvim_create_user_command("ToolchainCheck", function()
	require("config.toolchain_check").run()
end, { desc = "Compile, link and run temporary native examples" })
