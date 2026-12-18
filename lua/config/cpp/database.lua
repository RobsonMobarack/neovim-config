-- Share the out-of-tree CMake database without modifying the source tree.
local M = {}
local join = vim.fs.joinpath
local readable = function(path) return vim.fn.filereadable(path) == 1 end

function M.root_dir(buf, on_dir)
	local dir = vim.fs.dirname(vim.fs.normalize(vim.api.nvim_buf_get_name(buf)))
	local root = require("config.cpp.cmake").find_project_root(dir, vim.b[buf].cpp_root)
	if root then
		-- Preserve nested project databases and fixed flags.
		local explicit = vim.fs.root(buf, { { "compile_commands.json", "compile_flags.txt" } })
		if explicit and vim.fs.relpath(root, explicit) then root = explicit end
	end
	on_dir(root or vim.fs.root(buf, vim.lsp.config.clangd.root_markers or { ".git" }))
end

-- CMake can touch an unchanged database on every configure. Compare
-- contents in bounded chunks so F5/F9 do not restart clangd each time.
local function fingerprint(path)
	-- Bound synchronous work on very large workspaces.
	local stat = vim.uv.fs_stat(path)
	if not stat or stat.type ~= "file" or stat.size == 0 then return end
	if stat.size > 8 * 1024 * 1024 then
		return table.concat({ stat.mtime.sec, stat.mtime.nsec, stat.size }, ":")
	end
	local file = io.open(path, "rb")
	if not file then return end
	local parts = {}
	for chunk in file:lines(262144) do
		parts[#parts + 1] = vim.fn.sha256(chunk)
	end
	file:close()
	if #parts > 0 then return table.concat(parts) end
end

local function database(root)
	if not root or not readable(join(root, "CMakeLists.txt")) then return end
	for _, file in ipairs({ "compile_commands.json", "compile_flags.txt", "build/compile_commands.json" }) do
		if readable(join(root, file)) then return end
	end
	local compiler = require("config.cpp.compiler")
	local dir = require("config.cpp.build").cache_dir(root, compiler.resolve("c"), compiler.resolve("cpp"))
	local path = join(dir, "compile_commands.json")
	local stamp = fingerprint(path)
	if stamp then return path, stamp end
end

function M.before_init(params, config)
	config.cpp_managed = true
	local path, stamp = database(config.root_dir)
	config.cpp_database, config.cpp_database_stamp = path, stamp
	if path then
		params.initializationOptions = vim.tbl_extend("force", params.initializationOptions or {}, {
			compilationDatabasePath = vim.fs.dirname(path),
		})
	end
end

-- clangd consumes compilationDatabasePath at initialization. Replace only
-- the affected client when CMake creates or rewrites the database.
function M.refresh(root)
	local path, stamp = database(root)
	for _, client in ipairs(vim.lsp.get_clients({ name = "clangd" })) do
		local cfg = client.config
		if cfg.cpp_managed and cfg.root_dir == root and not client:is_stopped()
			and (cfg.cpp_database ~= path or cfg.cpp_database_stamp ~= stamp) then
			local buffers = vim.tbl_keys(client.attached_buffers)
			local id = vim.lsp.start(vim.deepcopy(cfg), {
				attach = false,
				reuse_client = function() return false end,
			})
			if id then
				client:stop()
				for _, buf in ipairs(buffers) do
					if vim.api.nvim_buf_is_loaded(buf) then vim.lsp.buf_attach_client(buf, id) end
				end
			end
		end
	end
end

return M
