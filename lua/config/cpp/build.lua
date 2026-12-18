local M = {}
local compiler = require("config.cpp.compiler")
local cmake = require("config.cpp.cmake")
local active_builds = {}

function M.cache_dir(key, c, cpp)
	local identity = table.concat({ key, c or "", cpp or "" }, "\n")
	local cache = vim.g.cpp_build_cache or vim.fs.joinpath(vim.fn.stdpath("cache"), "cpp")
	return vim.fs.joinpath(cache, vim.fn.sha256(identity):sub(1, 24))
end

function M.context(mode)
	local source = vim.fs.normalize(vim.api.nvim_buf_get_name(0))
	assert(source ~= "" and vim.bo.buftype == "", "Open a named source file")
	local directory = vim.fs.dirname(source)
	local language = vim.bo.filetype
	local root
	if mode ~= "single" then root = cmake.find_project_root(directory, vim.b.cpp_root) end
	local c_compiler, cpp_compiler
	if root then
		c_compiler = compiler.resolve("c")
		cpp_compiler = compiler.resolve("cpp")
	elseif language == "c" then
		c_compiler = assert(compiler.resolve(language))
	else
		cpp_compiler = assert(compiler.resolve(language))
	end
	return {
		source = source, language = language, root = root or directory,
		mode = root and "cmake" or "single",
		c_compiler = c_compiler, cpp_compiler = cpp_compiler,
		build_dir = M.cache_dir(root or source, c_compiler, cpp_compiler),
	}
end

-- A cancelled picker or a late process callback must never launch an old binary.
local function is_active(build)
	return active_builds[build.build_dir] == build
end

local function guarded(build, callback)
	if not is_active(build) then return end
	local ok, message = pcall(callback)
	if not ok then
		active_builds[build.build_dir] = nil
		vim.notify(tostring(message), vim.log.levels.ERROR)
	end
end

local function execute(build, command, on_success)
	local timeout = vim.g.cpp_build_timeout_ms or 120000
	build.process = vim.system(command, { cwd = build.root, text = true, timeout = timeout },
		vim.schedule_wrap(function(result)
			guarded(build, function()
				build.process = nil
				if result.code == 0 and result.signal == 0 then return on_success() end
				local output = (result.stdout or "") .. "\n" .. (result.stderr or "")
				vim.fn.setqflist({}, " ", {
					title = "C/C++ build: " .. build.root,
					lines = vim.split(output, "\n", { trimempty = true }),
					efm = "%f:%l:%c: %m,%f:%l: %m,%m",
				})
				vim.cmd("botright copen")
				if result.code == 124 then error("Build timed out after " .. timeout .. " ms", 0) end
				error("Build failed. See :copen", 0)
			end)
		end))
end

local function on_build_success(build, executable)
	assert(vim.fn.filereadable(executable) == 1, "Missing executable: " .. executable)
	active_builds[build.build_dir] = nil
	if build.action == "debug" then
		require("config.dap.cpp").launch(build.root, executable)
	elseif build.action == "run" then
		vim.cmd("botright new")
		local job = vim.fn.jobstart({ executable }, { term = true, cwd = build.root })
		assert(job > 0, "Cannot start " .. executable)
		vim.cmd("startinsert")
	else
		vim.notify("Built " .. executable)
	end
end

local function select_target(build)
	local targets = cmake.executable_targets(build.build_dir)
	local function build_target(target)
		guarded(build, function()
			if not target then
				active_builds[build.build_dir] = nil
				return
			end
			execute(build, cmake.build_command(build.build_dir, target), function()
				on_build_success(build, target.path)
			end)
		end)
	end
	if #targets == 1 then return build_target(targets[1]) end
	vim.ui.select(targets, {
		prompt = "CMake executable",
		format_item = function(target) return target.name end,
	}, build_target)
end

function M.start(action, mode)
	if action == "debug" and require("dap").session() then return require("dap").continue() end
	local build = M.context(mode)
	if active_builds[build.build_dir] then
		return vim.notify("Already building " .. build.root, vim.log.levels.WARN)
	end
	build.action = action
	build.buffer = vim.api.nvim_get_current_buf()
	active_builds[build.build_dir] = build
	guarded(build, function()
		if build.mode == "single" then
			local extension = vim.fn.fnamemodify(build.source, ":e"):lower()
			assert(vim.tbl_contains({ "c", "cc", "cpp", "cxx", "c++" }, extension), "Open a C or C++ source")
		end
		if vim.bo.modified then vim.cmd("update") end
		vim.fn.mkdir(build.build_dir, "p")
		if build.mode == "cmake" then
			execute(build, cmake.configure_command(build), function()
				local ok, err = pcall(function() require("config.cpp.database").refresh(build.root) end)
				if not ok then vim.notify("clangd refresh: " .. tostring(err), vim.log.levels.WARN) end
				select_target(build)
			end)
		else
			local command, executable = compiler.single_file_command(
				build.source, build.cpp_compiler or build.c_compiler, build.build_dir)
			execute(build, command, function() on_build_success(build, executable) end)
		end
	end)
end

function M.stop()
	local stopped = 0
	for directory, build in pairs(active_builds) do
		if build.buffer == vim.api.nvim_get_current_buf() then
			active_builds[directory] = nil
			if build.process then build.process:kill(9) end
			stopped = stopped + 1
		end
	end
	vim.notify(stopped == 0 and "No active build from this buffer" or "Build cancelled")
end

return M
