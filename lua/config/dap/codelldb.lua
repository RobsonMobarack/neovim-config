local M = {}

function M.path()
	local ok, settings = pcall(require, "mason.settings")
	local root = ok and settings.current.install_root_dir or vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
	local exe = vim.fn.has("win32") == 1 and "codelldb.exe" or "codelldb"
	local path = vim.fs.joinpath(root, "packages", "codelldb", "extension", "adapter", exe)
	if vim.fn.executable(path) == 1 then return path end
	local fallback = vim.fn.exepath(exe)
	if fallback ~= "" then return fallback end
end

function M.setup(dap)
	local function adapter(callback)
		local path = M.path()
		if not path then
			vim.notify("Install CodeLLDB with :MasonInstall codelldb", vim.log.levels.ERROR)
			return
		end
		callback({
			type = "server",
			host = "127.0.0.1",
			port = "${port}",
			executable = {
				command = path,
				args = { "--port", "${port}" },
				detached = vim.fn.has("win32") == 0,
			},
		})
	end
	dap.adapters.codelldb = adapter
	dap.adapters.rust_codelldb = adapter
end

function M.launch(cwd, output)
	local bins, seen = {}, {}
	for line in output:gmatch("[^\r\n]+") do
		local ok, item = pcall(vim.json.decode, line)
		if ok and type(item) == "table" and item.reason == "compiler-artifact"
			and type(item.executable) == "string" and vim.tbl_contains(item.target.kind, "bin")
			and not item.profile.test and not seen[item.executable] then
			seen[item.executable] = true
			table.insert(bins, item.executable)
		end
	end
	local function start(path)
		if not path then return end
		local dap = require("dap")
		if dap.session() then return vim.notify("A debug session is already active", vim.log.levels.WARN) end
		if vim.fn.filereadable(path) ~= 1 then return vim.notify("Missing binary: " .. path, vim.log.levels.ERROR) end
		dap.run({
			type = "rust_codelldb", request = "launch",
			name = "Rust: " .. vim.fs.basename(path),
			program = path, cwd = cwd, stopOnEntry = false,
		})
	end
	if #bins == 0 then
		vim.notify("Cargo produced no binary target. Open a binary crate.", vim.log.levels.WARN)
	elseif #bins == 1 then
		start(bins[1])
	else
		table.sort(bins)
		vim.ui.select(bins, { prompt = "Rust binary" }, start)
	end
end

return M
