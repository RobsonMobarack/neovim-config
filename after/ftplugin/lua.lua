local function run()
	local file = vim.api.nvim_buf_get_name(0)
	if vim.bo.buftype ~= "" or file == "" or vim.bo.modified or vim.fn.filereadable(file) ~= 1 then
		vim.notify("Save the Lua file before running it", vim.log.levels.WARN)
		return
	end
	local exe = vim.fn.exepath(vim.g.lua_interpreter or "lua")
	if exe == "" then
		vim.notify("Lua interpreter not found. Check PATH or vim.g.lua_interpreter", vim.log.levels.ERROR)
		return
	end
	vim.cmd("botright 12new")
	local job = vim.fn.jobstart({ exe, file }, { term = true, cwd = vim.fs.dirname(file) })
	if job > 0 then
		vim.cmd.startinsert()
	else
		vim.cmd.close()
		vim.notify("Could not start " .. exe, vim.log.levels.ERROR)
	end
end

vim.api.nvim_buf_create_user_command(0, "LuaRun", run, { desc = "Run saved script with external Lua" })
vim.keymap.set("n", "<F5>", "<Cmd>LuaRun<CR>", { buffer = true, desc = "Lua: Run saved script" })
vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. " | " or "")
	.. "silent! delcommand -buffer LuaRun | silent! nunmap <buffer> <F5>"
