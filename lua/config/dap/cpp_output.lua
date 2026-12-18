-- On Windows, the debuggee can inherit CodeLLDB's pipes. nvim-dap logs
-- those bytes separately and may delete the logs when the adapter exits.
local M = {}
local limit = 64 * 1024

local function append_log(dap, stream)
	local path = vim.fs.joinpath(vim.fn.stdpath("log"), "dap-codelldb-" .. stream .. ".log")
	local file = io.open(path, "rb")
	if not file then return end
	local size = file:seek("end") or 0
	local offset = math.max(0, size - limit)
	local text = file:seek("set", offset) and file:read(limit)
	file:close()
	if not text or text == "" then return end
	-- Windows text-mode logging can turn CRLF into CRCRLF.
	text = text:gsub("\r+\n", "\n"):gsub("\r+$", "\n")
	if offset > 0 then text = "[earlier output omitted]\n" .. text:gsub("^[\128-\191]+", "") end
	if stream == "stderr" then text = "[stderr] " .. text end
	dap.repl.append(text, "$", { newline = false })
end

function M.setup(dap)
	local sessions = setmetatable({}, { __mode = "k" })
	local before = dap.listeners.before
	local key = "cpp_console_output"
	before.event_initialized[key] = function(session)
		local cfg = session.config
		if not session.adapter.executable then return end
		if cfg.type == "codelldb" and cfg.request == "launch" and cfg.terminal == "console" then
			sessions[session] = {}
		end
	end
	before.event_output[key] = function(session, body)
		local seen = sessions[session]
		if seen and (body.category == "stdout" or body.category == "stderr") and (body.output or "") ~= "" then
			seen[body.category] = true
		end
	end
	local function finish(session)
		local seen = sessions[session]
		if not seen then return end
		sessions[session] = nil
		for _, stream in ipairs({ "stdout", "stderr" }) do
			if not seen[stream] then append_log(dap, stream) end
		end
	end
	before.event_exited[key] = finish
	before.event_terminated[key] = finish
end

return M
