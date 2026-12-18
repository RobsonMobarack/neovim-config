local M = {}
local build = require("config.cpp.build")

function M.attach()
	if vim.bo.filetype ~= "c" and vim.bo.filetype ~= "cpp" then return end
	if vim.b.cpp_commands_loaded then return end
	vim.b.cpp_commands_loaded = true
	local undo = { "unlet! b:cpp_commands_loaded" }

	local function register(name, callback, keys, description, allow_bang)
		vim.api.nvim_buf_create_user_command(0, name, callback, { bang = allow_bang, desc = description })
		table.insert(undo, "silent! delcommand -buffer " .. name)
		for _, key in ipairs(keys) do
			vim.keymap.set("n", key, "<Cmd>" .. name .. "<CR>", { buffer = true, desc = description })
			table.insert(undo, "silent! nunmap <buffer> " .. key)
		end
	end

	local function launch(action)
		return function(options)
			build.start(action, options.bang and "single" or "auto")
		end
	end
	register("CppBuild", launch("build"), { "<leader>cb" }, "C/C++: Build", true)
	register("CppRun", launch("run"), { "<F5>", "<leader>cr" }, "C/C++: Build and run", true)
	register("CppDebug", launch("debug"), { "<F9>", "<leader>dc", "<leader>dr" },
		"C/C++: Build and debug or continue", true)
	register("CppStop", build.stop, { "<leader>cx" }, "C/C++: Cancel build", false)
	register("CppInfo", function(options)
		local info = build.context(options.bang and "single" or "auto")
		local client = vim.lsp.get_clients({ name = "clangd", bufnr = 0 })[1]
		info.clangd = "not attached"
		if client then
			local cmd = client.config.cmd
			info.clangd = type(cmd) == "table" and cmd[1] or "custom command"
			info.compilation_database = client.config.cpp_database or "automatic discovery"
			info.clangd_version = (client.server_info or {}).version
			info.fallback_flags = (client.config.init_options or {}).fallbackFlags
		end
		vim.print(info)
	end, {}, "C/C++: Inspect build settings", true)

	vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. " | " or "") .. table.concat(undo, " | ")
end

return M
