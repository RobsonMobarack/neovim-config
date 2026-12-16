local M = {
	keys = {
		c = "check", b = "build", r = "run", t = "test",
		l = "clippy", f = "fmt", d = "doc", s = "stop",
	},
}

local active
local function warn(message)
	vim.notify(message, vim.log.levels.WARN, { title = "Cargo" })
end

local function report(task, result)
	local items, output = {}, {}
	for line in (result.stdout or ""):gmatch("[^\r\n]+") do
		local ok, event = pcall(vim.json.decode, line)
		if ok and type(event) == "table" and event.reason == "compiler-message" then
			local msg = event.message
			for _, span in ipairs(msg.spans) do
				if span.is_primary then
					local path = span.file_name
					if not path:match("^%a:[/\\]") and not path:match("^[/\\]") then
						path = vim.fs.joinpath(task.workspace, path)
						if vim.fn.filereadable(path) == 0 then
							path = vim.fs.joinpath(task.cwd, span.file_name)
						end
					end
					table.insert(items, {
						filename = path, lnum = span.line_start, col = span.column_start,
						vcol = 1, text = msg.message:gsub("\n", " "),
						type = msg.level == "error" and "E" or "W",
					})
					break
				end
			end
		elseif not (ok and type(event) == "table" and event.reason) then
			table.insert(output, line)
		end
	end
	local failed = result.code ~= 0 or result.signal ~= 0
	if failed then
		for line in (result.stderr or ""):gmatch("[^\r\n]+") do
			table.insert(output, line)
		end
		for _, line in ipairs(output) do
			table.insert(items, { valid = 0, text = line })
		end
	end
	local title = "cargo " .. task.name .. " [" .. task.cwd .. "]"
	if #items > 0 then
		vim.fn.setqflist({}, " ", { title = title, items = items })
		vim.cmd("botright copen")
	end
	vim.notify(title .. (failed and " failed" or " OK"), failed and vim.log.levels.ERROR or vim.log.levels.INFO)
end

local function spawn(task, args, done)
	local ok, process = pcall(vim.system, args, { cwd = task.cwd, text = true }, vim.schedule_wrap(function(result)
		if active == task then
			active = nil
			if task.stopped then
				vim.notify("Cargo stopped")
			else
				done(result)
			end
		end
	end))
	if ok then
		task.process = process
		active = task
	else
		warn(tostring(process))
	end
end

local function terminal(task)
	vim.cmd("botright new")
	local buf = vim.api.nvim_get_current_buf()
	local job = vim.fn.jobstart({ "cargo", "run" }, {
		cwd = task.cwd, term = true,
		on_exit = vim.schedule_wrap(function(_, code)
			if active == task then
				active = nil
				vim.notify("cargo run exited (" .. code .. ")")
			end
		end),
	})
	if job <= 0 then
		vim.cmd("close")
		return warn("Cannot start cargo run")
	end
	task.job = job
	active = task
	vim.keymap.set("n", "<leader>rs", function()
		if active == task then M.run("stop") end
	end, { buffer = buf, desc = "Stop cargo run" })
	vim.cmd("startinsert")
end

function M.run(name, debug_build)
	if name == "stop" then
		if not active then return warn("No active Cargo command") end
		active.stopped = true
		if active.job then
			vim.fn.jobstop(active.job)
		else
			active.process:kill(15)
		end
		return
	end
	if active then return warn("Already running cargo " .. active.name) end
	local cwd = vim.fs.root(0, "Cargo.toml")
	if not cwd then return warn("No Cargo.toml above this file") end
	if vim.fn.executable("cargo") ~= 1 then return warn("Cargo missing from PATH") end
	if vim.bo.modified then return warn("Save this buffer first") end
	local task = { name = name, cwd = cwd, workspace = cwd }
	if name == "run" then return terminal(task) end
	local args = { "cargo", name }
	if name == "fmt" then
		vim.list_extend(args, { "--", "--check" })
	else
		if debug_build then table.insert(args, "--bins") end
		if name == "clippy" then table.insert(args, "--all-targets") end
		if name == "doc" then table.insert(args, "--open") end
		table.insert(args, "--message-format=json")
	end
	spawn(task, { "cargo", "locate-project", "--workspace", "--message-format", "plain" }, function(info)
		if info.code == 0 then task.workspace = vim.fs.dirname(vim.trim(info.stdout)) end
		spawn(task, args, function(result)
			if debug_build and result.code == 0 and result.signal == 0 then
				require("config.dap.codelldb").launch(task.cwd, result.stdout or "")
			else
				report(task, result)
			end
		end)
	end)
end

function M.debug()
	local dap = require("dap")
	if dap.session() then return dap.continue() end
	if not require("config.dap.codelldb").path() then
		return warn("Install CodeLLDB with :MasonInstall codelldb")
	end
	M.run("build", true)
end

return M
