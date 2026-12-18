local M = {}

-- nvim-jdtls replaces Quickfix on failure but leaves the old list on success.
local function clear_resolved_failures(bufnr, tests, previous)
	if not tests or #tests == 0 or previous.title ~= "jdtls-tests" then return end

	local passed = {}
	for _, test in ipairs(tests) do
		if test.failed then return end
		if test.method then passed[test.method] = true end
	end

	local list = vim.fn.getqflist({ id = 0, changedtick = 0, items = 0 })
	if list.id ~= previous.id or list.changedtick ~= previous.changedtick then return end

	-- The pinned JUnit reporter prefixes each entry with the test method.
	local remaining = vim.tbl_filter(function(item)
		return item.bufnr ~= bufnr or not passed[item.text:match("^(%S+) ")]
	end, list.items)
	if #remaining < #list.items then
		vim.fn.setqflist({}, "r", { id = list.id, title = previous.title, items = remaining })
	end
end

function M.attach(bufnr)
	local function map(keys, action, no_debug, desc)
		vim.keymap.set("n", keys, function()
			local previous = vim.fn.getqflist({ id = 0, title = 0, changedtick = 0 })
			require("jdtls")[action]({
				bufnr = bufnr,
				config = { noDebug = no_debug },
				after_test = function(_, tests)
					clear_resolved_failures(bufnr, tests, previous)
				end,
			})
		end, { buffer = bufnr, silent = true, desc = "Java: " .. desc })
	end

	map("<leader>jt", "test_class", false, "Debug test class")
	map("<leader>jn", "test_nearest_method", false, "Debug nearest test")
	map("<leader>jT", "test_class", true, "Run test class")
	map("<leader>jN", "test_nearest_method", true, "Run nearest test")
end

return M
