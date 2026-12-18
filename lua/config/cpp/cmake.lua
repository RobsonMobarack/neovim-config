local M = {}
local join = vim.fs.joinpath

function M.find_project_root(directory, override)
	if override then
		local root = vim.fs.normalize(vim.fn.fnamemodify(override, ":p"))
		assert(vim.fn.filereadable(join(root, "CMakeLists.txt")) == 1, "Invalid b:cpp_root")
		return root
	end
	-- Prefer the outer project within a repository. Outside Git stay local.
	local nearest, outermost
	while directory do
		if vim.fn.filereadable(join(directory, "CMakeLists.txt")) == 1 then
			nearest = nearest or directory
			outermost = directory
		end
		if vim.uv.fs_stat(join(directory, ".git")) then return outermost end
		local parent = vim.fs.dirname(directory)
		if parent == directory then break end
		directory = parent
	end
	return nearest
end

function M.configure_command(context)
	local query = join(context.build_dir, ".cmake", "api", "v1", "query")
	vim.fn.mkdir(query, "p")
	assert(vim.fn.writefile({}, join(query, "codemodel-v2")) == 0, "Cannot write CMake query")
	local command = { "cmake", "-S", context.root, "-B", context.build_dir,
		"-G", "Ninja", "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" }
	-- Let CMake determine which languages the project actually enables.
	if context.c_compiler then
		table.insert(command, "-DCMAKE_C_COMPILER=" .. context.c_compiler)
	end
	if context.cpp_compiler then
		table.insert(command, "-DCMAKE_CXX_COMPILER=" .. context.cpp_compiler)
	end
	return command
end

function M.executable_targets(build_dir)
	local reply_dir = join(build_dir, ".cmake", "api", "v1", "reply")
	local function read_json(name)
		return vim.json.decode(table.concat(vim.fn.readfile(join(reply_dir, name)), "\n"))
	end
	local latest
	for name in vim.fs.dir(reply_dir) do
		if name:match("^index%-.*%.json$") and (not latest or name > latest) then latest = name end
	end
	local index = read_json(assert(latest, "Missing CMake File API reply"))
	local reply = assert(index.reply["codemodel-v2"], "Missing CMake codemodel")
	local model = read_json(assert(reply.jsonFile, reply.error or "Invalid CMake codemodel"))
	local targets = {}
	-- Ninja is single-config. Use artifacts to respect custom output paths.
	for _, reference in ipairs(model.configurations[1].targets or {}) do
		local target = read_json(reference.jsonFile)
		if target.type == "EXECUTABLE" and target.artifacts and target.artifacts[1] then
			local path = target.artifacts[1].path
			if not path:match("^/") and not path:match("^%a:/") then path = join(build_dir, path) end
			table.insert(targets, { name = target.name, path = path })
		end
	end
	assert(#targets > 0, "No CMake executable target found. Check :CppInfo")
	return targets
end

function M.build_command(build_dir, target)
	return { "cmake", "--build", build_dir, "--target", target.name }
end

return M
