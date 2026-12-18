local M = {}
local project = require("config.java.project")
local windows = require("core.platform").is_windows
local active, logs = {}, {}
local tasks = {
	maven = { compile = "compile", test = "test", build = "package", clean = "clean" },
	gradle = { compile = "classes", test = "test", build = "build", clean = "clean" },
}

local function warn(message)
	vim.notify(message, vim.log.levels.WARN, { title = "Java build" })
end

function M.diagnostics(root, lines)
	local items, seen = {}, {}
	for _, line in ipairs(lines) do
		local path, row, col, message = line:match("^%[ERROR%]%s+(.+%.java):%s*%[(%d+),%s*(%d+)%]%s*(.*)")
		if not path then
			path, row, message = line:match("^%s*(.+%.java):(%d+):%s*(.*)")
		end
		if path then
			-- Maven may report /C:/... for a Windows drive. Keep POSIX and UNC paths intact.
			if root:match("^%a:[/\\]") then
				path = path:gsub("^/(%a:[/\\])", "%1")
			end
			if not path:match("^[/\\]") and not path:match("^%a:[/\\]") then
				path = vim.fs.joinpath(root, path)
			end
			-- Maven repeats compiler errors in its final failure summary.
			local key = table.concat({ path, row, col or "1", message }, "\0")
			if not seen[key] then
				seen[key] = true
				table.insert(items, { filename = path, lnum = tonumber(row), col = tonumber(col) or 1,
					type = "E", text = message })
			end
		end
	end
	return items
end

local function quickfix_state()
	return vim.fn.getqflist({ id = 0, title = 0, changedtick = 0 })
end

local function show(result, full)
	local items = full and {} or M.diagnostics(result.root, result.lines)
	if #items == 0 then
		for _, line in ipairs(result.lines) do
			table.insert(items, { valid = 0, text = line })
		end
	end
	if #items == 0 then return warn("No build output") end
	vim.fn.setqflist({}, " ", { title = result.title, items = items })
	vim.cmd("botright copen")
end

function M.run(action, clean_first)
	local p, err = project.resolve(vim.api.nvim_buf_get_name(0), vim.b.java_build_root, windows)
	if not p then return warn(err) end
	if action == "info" then return vim.print(p) end
	local root = p.root
	if action == "log" then
		if not logs[root] then return warn("No completed build for " .. root) end
		return show(logs[root], true)
	end
	local task = tasks[p.tool][action]
	if not task then return warn("Use :JavaBuild compile, test, build, clean, info or log") end
	if p.error then return warn(p.error) end
	if active[root] then return warn("Already running " .. active[root]) end
	if vim.bo.modified then return warn("Save this buffer first") end

	local flags = p.tool == "maven" and { "-B", "-ntp", "-Dstyle.color=never" } or { "--console=plain" }
	local command = vim.list_extend(p.command, flags)
	local rebuild = clean_first and task ~= "clean"
	if rebuild then table.insert(command, "clean") end
	table.insert(command, task)
	local previous = quickfix_state()
	local title = p.tool .. (rebuild and " clean " or " ") .. task .. " [" .. root .. "]"
	local ok, process = pcall(vim.system, command, { cwd = root, text = true }, vim.schedule_wrap(function(result)
		active[root] = nil
		local output = (result.stdout or "") .. "\n" .. (result.stderr or "")
		local lines = vim.split(output:gsub("\27%[[%d;]*m", ""), "\n", { trimempty = true })
		logs[root] = { root = root, title = title, lines = lines }
		if result.code ~= 0 or result.signal ~= 0 then
			show(logs[root], false)
			return vim.notify(title .. " failed", vim.log.levels.ERROR)
		end
		if previous.title == title and vim.deep_equal(previous, quickfix_state()) then
			vim.fn.setqflist({}, "r", { id = previous.id, title = title, items = {} })
		end
		if p.tool == "maven" and action == "compile" and output:find("Nothing to compile", 1, true) then
			vim.notify(title .. " (Maven skipped compilation in at least one module. Use :JavaBuild! compile for a clean build.) OK")
			return
		end
		vim.notify(title .. " OK")
	end))
	if not ok then return warn(tostring(process)) end
	active[root] = title
	vim.notify("Started " .. title)
end

return M
