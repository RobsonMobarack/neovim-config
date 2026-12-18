local M = {}
local host = "127.0.0.1"

local function port()
	local value = vim.g.osv_port
	if value == nil then return 8086 end
	if type(value) == "number" and value >= 1 and value <= 65535 and value % 1 == 0 then
		return value
	end
	vim.notify("Set vim.g.osv_port to an integer from 1 to 65535.", vim.log.levels.ERROR)
end

local function profile()
	return { type = "nlua", request = "attach", name = "Attach to running Neovim instance" }
end

function M.start()
	local number = port()
	if not number then return end
	local ok, osv = pcall(require, "osv")
	if not ok then return vim.notify(tostring(osv), vim.log.levels.ERROR) end
	if osv.is_running() then
		vim.notify("OSV is already running in this instance.", vim.log.levels.WARN)
		return
	end
	local started, server = pcall(osv.launch, { host = host, port = number })
	if not started then
		vim.notify("OSV launch failed: " .. tostring(server), vim.log.levels.ERROR)
		return
	end
	-- OSV reports its own startup failures and returns nil in that case.
	if not server then return end
	if server.port ~= number then
		osv.stop()
		vim.notify("OSV could not use port " .. number, vim.log.levels.ERROR)
		return
	end
	return server
end

function M.attach()
	if not port() then return end
	local osv = package.loaded.osv
	if osv and osv.is_running() then
		vim.notify("Use a second Neovim instance to attach to OSV.", vim.log.levels.WARN)
		return
	end
	require("dap").run(profile())
end

function M.setup(dap)
	dap.adapters.nlua = function(callback, config)
		local number = config.port or port()
		if number then callback({ type = "server", host = config.host or host, port = number }) end
	end
	dap.configurations.lua = { profile() }
end

return M
