-- Fallback for CMake clients that do not implement textDocument/definition.
local M = {}

local function locations(root, output)
	local results = {}
	for line in output:gmatch("[^\n]+") do
		local event = vim.json.decode(line)
		local data = event.data
		if event.type == "match" and data.path.text and data.lines.text then
			local prefix = data.lines.text:match('^%s*%a+%s*%(%s*"?')
			if prefix then
				local _, breaks = prefix:gsub("\n", "")
				local pos = { line = data.line_number - 1 + breaks, character = #prefix:match("[^\n]*$") }
				local path = vim.fs.normalize(vim.fs.joinpath(root, data.path.text))
				results[#results + 1] = {
					uri = vim.uri_from_fname(path),
					range = { start = pos, ["end"] = pos },
					label = data.path.text .. ":" .. (pos.line + 1),
				}
			end
		end
	end
	return results
end

function M.definition()
	local buf = vim.api.nvim_get_current_buf()
	if #vim.lsp.get_clients({ bufnr = buf, method = "textDocument/definition" }) > 0 then
		return vim.lsp.buf.definition()
	end

	local name = vim.fn.expand("<cword>")
	if not name:match("^[A-Za-z_][A-Za-z_0-9]*$") then
		return vim.notify("Place the cursor on a CMake command")
	end
	local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
	local root = require("config.cpp.cmake").find_project_root(dir, vim.b[buf].cpp_root) or dir
	if vim.fn.executable("rg") == 0 then
		return vim.notify("CMake navigation requires ripgrep (rg)", vim.log.levels.WARN)
	end

	local win = vim.api.nvim_get_current_win()
	local cursor = vim.api.nvim_win_get_cursor(win)
	local function current()
		return vim.api.nvim_get_current_win() == win and vim.api.nvim_get_current_buf() == buf
			and vim.deep_equal(vim.api.nvim_win_get_cursor(win), cursor)
	end
	local function jump(item)
		if item and current() then
			vim.lsp.util.show_document(item, "utf-8", { focus = true })
		end
	end

	local pattern = [[^[ \t]*(function|macro)[ \t]*\(\s*"?]] .. name .. [["?([\s)])]]
	local args = {
		"rg", "--no-config", "--json", "-i", "-U", "-g", "CMakeLists.txt", "-g", "*.cmake",
		"-g", "!**/CMakeFiles/**", "-g", "!**/build/**", "--", pattern, ".",
	}
	vim.system(args, { cwd = root, text = true, timeout = 10000 }, vim.schedule_wrap(function(result)
		if not current() then return end
		if result.code ~= 0 and result.code ~= 1 then
			return vim.notify("CMake search failed: " .. (result.stderr or result.code), vim.log.levels.WARN)
		end
		local items = locations(root, result.stdout or "")
		if #items == 0 then
			vim.notify("No CMake function or macro found for " .. name)
		elseif #items == 1 then
			jump(items[1])
		else
			vim.ui.select(items, {
				prompt = "CMake definition of " .. name,
				format_item = function(item) return item.label end,
			}, jump)
		end
	end))
end

return M
