-- Temporary compatibility shim for nvim-dap 844fb68 (Windows stdio).
-- Install before dap.session loads. Never write to the plugin checkout.
local M = { status = "inactive" }

local function skip(reason)
	M.status = reason
	vim.notify("Python DAP shutdown workaround skipped: " .. reason, vim.log.levels.WARN)
end

function M.install(dir)
	if not require("core.platform").is_windows or vim.g.dap_python_grace == false then return end
	if package.loaded["dap.session"] or package.preload["dap.session"] then
		return skip("dap.session already loaded or registered")
	end
	local path = vim.fs.joinpath(dir, "lua", "dap", "session.lua")
	local ok, lines = pcall(vim.fn.readfile, path)
	if not ok then return skip("cannot read " .. path) end

	-- Fail closed on source drift. Review before supporting a new revision.
	local expected = {
		[1553] = "",
		[1554] = "local function sigint(cb)",
		[1555] = "if not handle or handle:is_closing() then",
		[1559] = 'handle:kill("sigint")',
		[1563] = "if handle:is_closing() then",
		[1569] = 'handle:kill("sigkill")',
		[1591] = "stdin:close(function()",
		[1592] = "sigint(cb)",
		[1608] = "handle, pid_or_err = uv.spawn(adapter.command, spawn_opts, function(code)",
		[1632] = "session.client.close = onexit",
	}
	for i, text in pairs(expected) do
		if vim.trim(lines[i] or "") ~= text then return skip("unexpected session.lua at " .. i) end
	end

	-- Keep upstream line numbers and its escalation path. Closing stdin lets
	-- debugpy finish normally. Retry once only if the process is still alive.
	lines[1553] = "local graceful, grace_started = adapter.options and adapter.options.python_grace == true, false"
	lines[1559] = ([[
if graceful and not grace_started then
	local timer = assert(uv.new_timer())
	grace_started = true
	timer:start(1000, 0, function()
		timer:close()
		sigint(cb)
	end)
	return
end
handle:kill("sigint")]]):gsub("\n", " ")
	-- A completed process handle may still report is_closing() == false.
	lines[1608] = lines[1608] .. " if graceful and handle and not handle:is_closing() then handle:close() end"
	local loader, err = loadstring(table.concat(lines, "\n"), "@" .. path)
	if not loader then return skip(err) end
	package.preload["dap.session"] = function(...)
		M.status = "loaded"
		return loader(...)
	end
	M.status = "registered"
end

return M
