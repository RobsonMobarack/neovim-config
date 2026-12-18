-- Run with nvim --headless -u NONE -i NONE -n -l tests/unit/cpp_output_test.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")
local stdpath = vim.fn.stdpath
local result = {}
local before = { event_initialized = {}, event_output = {}, event_exited = {}, event_terminated = {} }
local dap = {
	listeners = { before = before },
	repl = { append = function(text) table.insert(result, text) end },
}
require("config.dap.cpp_output").setup(dap)
local function emit(name, session, body)
	for _, fn in pairs(before["event_" .. name]) do fn(session, body) end
end
local function run()
	vim.fn.stdpath = function(name) return name == "log" and dir or stdpath(name) end
	local session = {
		adapter = { executable = {} },
		config = { type = "codelldb", request = "launch", terminal = "console" },
	}
	local function check(expected, category)
		result = {}
		emit("initialized", session)
		emit("output", session, { category = category or "console", output = "native" })
		emit("exited", session)
		emit("terminated", session)
		assert(vim.deep_equal(result, expected), vim.inspect(result))
	end
	check({})
	local function write(stream, text)
		assert(vim.fn.writefile({ text }, vim.fs.joinpath(dir, "dap-codelldb-" .. stream .. ".log"), "b") == 0)
	end
	write("stdout", "Result: 42")
	write("stderr", "warning")
	check({ "Result: 42", "[stderr] warning" })
	check({ "[stderr] warning" }, "stdout")
	check({ "Result: 42" }, "stderr")
	for _, ending in ipairs({ "\n", "\r\n", "\r\r\n", "\r" }) do
		for _, stream in ipairs({ "stdout", "stderr" }) do
			local path = vim.fs.joinpath(dir, "dap-codelldb-" .. stream .. ".log")
			local file = assert(io.open(path, "wb"))
			assert(file:write("Result: 42", ending))
			assert(file:close())
		end
		check({ "Result: 42\n", "[stderr] Result: 42\n" })
	end
	session.config.type = "rust_codelldb"
	check({})
	session.config.type = "codelldb"
	session.config.terminal = "integrated"
	check({})
end
local ok, err = pcall(run)
vim.fn.stdpath = stdpath
vim.fn.delete(dir, "rf")
assert(ok, err)
print("C/C++ console fallback: OK")
