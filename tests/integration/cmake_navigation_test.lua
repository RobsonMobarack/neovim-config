vim.opt.runtimepath:prepend(vim.fn.getcwd())
require("config.autocmds").setup()
local root = vim.fn.tempname() .. " CMake navigation"
local join = vim.fs.joinpath
local function check()
	assert(vim.fn.executable("rg") == 1, "ripgrep is required")
	vim.fn.mkdir(join(root, "cmake"), "p")
	vim.fn.mkdir(join(root, "build"), "p")
	local main = join(root, "CMakeLists.txt")
	vim.fn.writefile({ "project(Demo)", "configure_demo(demo)", "MY_MACRO()", "duplicate()" }, main)
	vim.fn.writefile({
		"# function(configure_demo)", "function(configure_demo_extra)", "endfunction()",
		"FUNCTION(Configure_Demo target)", "endfunction()", "macro(", "  my_macro)", "endmacro()",
		"function(duplicate)", "endfunction()",
	}, join(root, "cmake", "My Options.cmake"))
	vim.fn.writefile({ "macro(duplicate)", "endmacro()" }, join(root, "Other.cmake"))
	vim.fn.writefile({ "function(configure_demo)" }, join(root, "build", "Generated.cmake"))
	vim.cmd.edit(vim.fn.fnameescape(main))
	vim.bo.filetype = "cmake"
	local buf = vim.api.nvim_get_current_buf()
	vim.api.nvim_exec_autocmds("LspAttach", { group = "UseLspConfig", buffer = buf })
	local function go(row)
		vim.api.nvim_win_set_cursor(0, { row, 0 })
		vim.api.nvim_feedkeys("gd", "mx", false)
	end
	for row, target in ipairs({ 4, 7 }) do
		go(row + 1)
		assert(vim.wait(5000, function() return vim.api.nvim_get_current_buf() ~= buf end))
		assert(vim.fn.expand("%:t") == "My Options.cmake" and vim.fn.line(".") == target)
		assert(vim.fn.expand("<cword>"):lower() == (row == 1 and "configure_demo" or "my_macro"))
		vim.api.nvim_feedkeys(vim.keycode("<C-o>"), "nx", false)
		assert(vim.api.nvim_get_current_buf() == buf and vim.fn.line(".") == row + 1)
	end
	local count
	vim.ui.select = function(items, _, callback)
		count = #items
		callback(nil)
	end
	go(4)
	assert(vim.wait(5000, function() return count ~= nil end) and count == 2)
	assert(vim.api.nvim_get_current_buf() == buf)
	local called = false
	vim.lsp.get_clients = function(opts)
		assert(opts.bufnr == buf and opts.method == "textDocument/definition")
		return { {} }
	end
	vim.lsp.buf.definition = function() called = true end
	go(2)
	assert(called)
end
local select_item, clients, definition = vim.ui.select, vim.lsp.get_clients, vim.lsp.buf.definition
local ok, err = pcall(check)
vim.ui.select, vim.lsp.get_clients, vim.lsp.buf.definition = select_item, clients, definition
vim.fn.delete(root, "rf")
assert(ok, err)
print("CMake gd, jump list, ambiguous names and native LSP priority: OK")
