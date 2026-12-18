vim.api.nvim_buf_create_user_command(0, "JavaBuild", function(opts)
	require("config.java.build").run(opts.args, opts.bang)
end, {
	nargs = 1,
	bang = true,
	desc = "Run a Maven or Gradle project task",
	complete = function(prefix)
		return vim.tbl_filter(function(name)
			return vim.startswith(name, prefix)
		end, { "info", "compile", "test", "build", "clean", "log" })
	end,
})
vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. " | " or "")
	.. "silent! delcommand -buffer JavaBuild"
