local M = {}
local platform = require("core.platform")
local drivers = {
	c = { variable = "CC", candidates = { "clang", "gcc", "cc" } },
	cpp = { variable = "CXX", candidates = { "clang++", "g++", "c++" } },
}

function M.resolve(language)
	local driver = drivers[language]
	local override = vim.env[driver.variable]
	local candidates = vim.list_extend({}, driver.candidates)
	if platform.is_windows and platform.arch == "x86_64" then
		table.insert(candidates, 1, "x86_64-w64-mingw32-" .. candidates[1])
	end
	if override and override ~= "" then candidates = { override } end
	for _, name in ipairs(candidates) do
		local path = vim.fn.exepath(name)
		if path ~= "" then return vim.fs.normalize(path) end
	end
	return nil, "Cannot resolve " .. driver.variable .. " (" .. table.concat(candidates, ", ") .. ")"
end

function M.single_file_command(source, compiler, build_dir)
	local output = vim.fs.joinpath(build_dir, platform.is_windows and "app.exe" or "app")
	local driver = vim.fs.basename(compiler):lower():gsub("%.exe$", "")
	if driver == "cl" or driver == "clang-cl" then
		return { compiler, "/nologo", "/Od", "/Z7", "/EHsc", source,
			"/Fo" .. vim.fs.joinpath(build_dir, "app.obj"), "/Fe" .. output, "/link", "/DEBUG" }, output
	end
	return { compiler, "-g", "-O0", source, "-o", output }, output
end

return M
