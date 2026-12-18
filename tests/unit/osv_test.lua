vim.opt.runtimepath:prepend(vim.fn.getcwd())
local module = require("config.dap.osv")
local launches, runs, messages = 0, 0, {}
local running, failure, last
local dap = { adapters = {}, configurations = {} }
dap.run = function(config)
	runs = runs + 1
	assert(vim.deep_equal(config, dap.configurations.lua[1]))
	dap.adapters.nlua(function(adapter) last = adapter end, config)
end
package.loaded.dap = dap
package.loaded.osv = {
	is_running = function() return running end,
	launch = function(opts)
		launches = launches + 1
		if failure == "nil" then return nil end
		if failure == "throw" then error("launch exception") end
		running = true
		return opts
	end,
}
module.setup(dap)
require("config.dap.keymaps").setup_osv()
local start = vim.fn.maparg("<leader>ds", "n", false, true).callback
local attach = vim.fn.maparg("<leader>dl", "n", false, true).callback
local notify = vim.notify
vim.notify = function(message) table.insert(messages, message) end
local server = start()
assert(server.host == "127.0.0.1" and server.port == 8086)
start()
attach()
assert(launches == 1 and runs == 0)
running = false
attach()
assert(last.host == server.host and last.port == server.port and last.type == "server")
vim.g.osv_port = 9090
attach()
assert(last.port == 9090 and start().port == 9090)
running = false
for _, port in ipairs({ 0, -1, 65536, 2.5, "8086" }) do
	vim.g.osv_port = port
	start()
	attach()
end
assert(launches == 2 and runs == 2)
vim.g.osv_port = nil
failure = "nil"
local count = #messages
assert(start() == nil and #messages == count)
failure = "throw"
assert(start() == nil and messages[#messages]:find("launch exception", 1, true))
dap.adapters.nlua(function(adapter) last = adapter end, { host = "localhost", port = 9092 })
assert(last.host == "localhost" and last.port == 9092)
vim.notify = notify
print("OSV mappings, adapter and launch failures: OK")
