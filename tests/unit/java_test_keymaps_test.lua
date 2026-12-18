-- Run from the configuration root with nvim --headless -u NONE -i NONE -n -l tests/unit/java_test_keymaps_test.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.g.mapleader = " "
local buf = vim.api.nvim_get_current_buf()
local other = vim.api.nvim_create_buf(true, false)
local class, method = "test_class", "test_nearest_method"
local action, options
package.loaded.jdtls = {
	test_class = function(opts) action, options = class, opts end,
	test_nearest_method = function(opts) action, options = method, opts end,
}
require("config.dap.java_tests").attach(buf)

local function launch(key, expected, no_debug)
	vim.fn.maparg(" j" .. key, "n", false, true).callback()
	assert(action == expected and options.bufnr == buf and options.config.noDebug == no_debug)
	return options.after_test
end

local function seed(title)
	vim.fn.setqflist({}, " ", { title = title, items = {
		{ bufnr = buf, lnum = 1, text = "first expected 43" },
		{ bufnr = buf, lnum = 2, text = "second expected 12" },
		{ bufnr = other, lnum = 1, text = "first unrelated" },
	} })
end

local passed = { { method = "first", failed = false } }
seed("jdtls-tests")
launch("t", class, false)({}, { { method = "first", failed = true } })
launch("n", method, false)({}, {})
assert(#vim.fn.getqflist() == 3)
launch("N", method, true)({}, passed)
local items = vim.fn.getqflist()
assert(#items == 2 and items[1].lnum == 2 and items[2].bufnr == other)
launch("T", class, true)({}, { passed[1], { method = "second", failed = false } })
assert(#vim.fn.getqflist() == 1 and vim.fn.getqflist()[1].bufnr == other)

seed("build")
launch("t", class, false)({}, passed)
assert(#vim.fn.getqflist() == 3)
seed("jdtls-tests")
local finish = launch("n", method, false)
vim.fn.setqflist({ { bufnr = buf, lnum = 1, text = "new error" } }, "a")
finish({}, passed)
assert(#vim.fn.getqflist() == 4)
print("Java test mappings and JUnit Quickfix: OK")
