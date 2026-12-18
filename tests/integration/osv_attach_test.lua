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
	local ready = false
	dap.listeners.after.event_initialized.osv_check = function(session)
		ready = session.config.type == "nlua"
	end
	fn.maparg("<leader>dl", "n", false, true).callback()
	assert(vim.wait(15000, function() return ready end), "OSV initialization timed out")
	assert(vim.wait(5000, function() return remote('return require("osv").is_attached()') == true end), "Target did not attach")
	print("OSV attach: OK")
	dap.disconnect({ terminateDebuggee = false })
	assert(vim.wait(6000, function() return dap.session() == nil end), "DAP disconnect timed out")
	assert(remote("return 6 * 7") == 42, "Target did not survive disconnect")
	print("OSV disconnect: OK")
end
local ok, err = pcall(check)
pcall(fn.rpcnotify, child, "nvim_command", "qa!")
if fn.jobwait({ child }, 3000)[1] == -1 then pcall(fn.jobstop, child) end
assert(ok, err)
