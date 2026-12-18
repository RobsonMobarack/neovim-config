-- Two clean Neovim instances. Use the existing lazy.nvim installations.
local fn = vim.fn
local root = fn.getcwd()
local lazy = vim.fs.joinpath(fn.stdpath("data"), "lazy")
local plugin = vim.fs.joinpath(lazy, "one-small-step-for-vimkind")
local dap_dir = vim.fs.joinpath(lazy, "nvim-dap")
for _, path in ipairs({ root, plugin, dap_dir }) do
	assert(fn.isdirectory(path) == 1, "Missing " .. path)
	vim.opt.runtimepath:prepend(path)
end
local dap = require("dap")
require("config.dap.osv").setup(dap)
require("config.dap.keymaps").setup_osv()
require("config.dap.keymaps").setup()
local file = vim.fs.normalize(fn.tempname() .. " OSV check.lua")
local done = file .. ".done"
assert(fn.writefile({
    "local function multiply(a, b)",
    "    local result = a * b",
    "    return result",
    "end",
    "",
    "local first = 6",
    "local second = 7",
    "",
    "local answer = multiply(first, second)",
    "",
    "vim.fn.writefile({tostring(answer)}, vim.g.osv_done)",
},file)==0)
vim.cmd.edit(fn.fnameescape(file))
local buf = vim.api.nvim_get_current_buf()
local function key(k)
    local mapping = fn.maparg(k, "n", false, true)
    assert(type(mapping.callback)=="function", "No callback for "..k)
    mapping.callback()
end
vim.api.nvim_win_set_cursor(0,{9,0})
key("<leader>db")
local child = fn.jobstart({ vim.v.progpath, "--headless", "--embed", "-u", "NONE", "-i", "NONE", "-n" }, { rpc = true })
assert(child > 0, "Could not start the target Neovim")
local function remote(code, ...)
	return fn.rpcrequest(child, "nvim_exec_lua", code, { ... })
end
local function check()
	-- Ask the OS for an available loopback port, leaving port 8086 untouched.
	local socket = assert(vim.uv.new_tcp())
	assert(socket:bind("127.0.0.1", 0))
	vim.g.osv_port = socket:getsockname().port
	socket:close()
	local server = remote([[
		local root, plugin, number = ...
		vim.opt.runtimepath:prepend(root)
		vim.opt.runtimepath:prepend(plugin)
		vim.g.osv_port = number
		require("config.dap.keymaps").setup_osv()
		local result = vim.fn.maparg("<leader>ds", "n", false, true).callback()
		assert(result, vim.fn.execute("messages"))
		return result
	]], root, plugin, vim.g.osv_port)
	assert(server.port == vim.g.osv_port and server.host == "127.0.0.1", vim.inspect(server))
	local stops = 0
	dap.listeners.before.event_stopped.osv_check = function(_, event)
		stops = stops + 1
		print("DAP stopped: " .. tostring(event.reason))
	end
	key("<leader>dl")
	assert(vim.wait(15000, function()
		local session = dap.session()
		return session and session.initialized
	end), "DAP configuration timed out")
	assert(vim.wait(5000, function() return remote('return require("osv").is_attached()') == true end), "Target did not attach")
	print("OSV attached, breakpoints configured")
	local function wait_stop(label, count, line)
		local arrived = vim.wait(10000, function()
			if fn.filereadable(done) == 1 then return true end
			local session = dap.session()
			if not session then return true end
			local frame = session.current_frame
			return stops >= count and session.stopped_thread_id and frame and frame.line == line
				and vim.api.nvim_get_current_buf() == buf and fn.line(".") == line
		end)
		local session = assert(dap.session(), label .. ": disconnected")
		local frame = session.current_frame or {}
		if fn.filereadable(done) == 1 then error(label .. ": finished before expected stop, output=" .. fn.readfile(done)[1]) end
		assert(arrived, ("%s: expected line %d, stops=%d, frame=%s, path=%s"):format(label, line, stops,
			tostring(frame.line), tostring((frame.source or {}).path)))
		print(label .. " OK: line " .. line)
	end
	-- Do not block the debugger while the target is suspended.
	assert(fn.rpcnotify(child, "nvim_exec_lua", [[
		local file, done = ...
		vim.g.osv_done = done
		local ok, err = pcall(function()
			vim.cmd.edit(vim.fn.fnameescape(file))
			vim.cmd("luafile %")
		end)
		if not ok then vim.fn.writefile({tostring(err)},done) end
	]], {file,done}) == 1)
	wait_stop("Breakpoint", 1, 9)
	key("<F11>")
	wait_stop("F11", 2, 2)
	key("<F10>")
	wait_stop("F10", 3, 3)
	key("<F12>")
	wait_stop("F12", 4, 11)
	key("<F9>")
	assert(vim.wait(8000, function() return fn.filereadable(done)==1 end), "F9: no result")
	assert(fn.readfile(done)[1]=="42",vim.inspect(fn.readfile(done)))
	print("F9 OK: 42")
	dap.disconnect({ terminateDebuggee = false })
	assert(vim.wait(6000, function() return dap.session() == nil end), "DAP disconnect timed out")
	assert(remote("return 6 * 7") == 42, "Target did not survive disconnect")
	print("OSV disconnect: OK")
end
local ok, err = pcall(check)
pcall(fn.rpcnotify, child, "nvim_command", "qa!")
if not ok then pcall(fn.jobstop, child) end
if fn.jobwait({ child }, 3000)[1] == -1 then pcall(fn.jobstop, child) end
assert(ok, err)
