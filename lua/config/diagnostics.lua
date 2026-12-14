---------------------------------------------------------------
-- Diagnostic configuration
---------------------------------------------------------------

local M = {}

local diagnostic = vim.diagnostic
local severity = diagnostic.severity

---------------------------------------------------------------
-- Diagnostic summary
---------------------------------------------------------------

function M.summary(bufnr)
	bufnr = bufnr or 0

	local diagnostics = diagnostic.get(bufnr)
	local summary = {}

	for _, item in ipairs(diagnostics) do
		local source = item.source

		if not source and item.namespace then
			source = diagnostic.get_namespace(item.namespace).name
		end

		source = source or "unknown"

		local level = severity[item.severity] or "UNKNOWN"

		if not summary[source] then
			summary[source] = {
				ERROR = 0,
				WARN = 0,
				INFO = 0,
				HINT = 0,
				total = 0,
			}
		end

		local entry = summary[source]

		entry[level] = (entry[level] or 0) + 1
		entry.total = entry.total + 1
	end

	return summary
end

---------------------------------------------------------------
-- Diagnostic display
---------------------------------------------------------------

function M.setup()
	diagnostic.config({
		virtual_text = false,
		virtual_lines = false,

		signs = {
			severity = {
				min = severity.WARN,
			},
		},

		underline = true,
		update_in_insert = false,
		severity_sort = true,

		float = {
			border = "rounded",
			source = true,
			header = "",
			focusable = true,
		},
	})

	-----------------------------------------------------------
	-- Diagnostic keymaps
	-----------------------------------------------------------

	vim.keymap.set("n", "<leader>xf", function()
		diagnostic.open_float({
			scope = "line",
			focusable = true,
		})
	end, {
		desc = "Show line diagnostics",
		silent = true,
	})

	-----------------------------------------------------------
	-- Diagnostic commands
	-----------------------------------------------------------

	vim.api.nvim_create_user_command("DiagnosticSummary", function()
		vim.print(M.summary(0))
	end, {
		desc = "Show diagnostic counts by source and severity",
		force = true,
	})
end

return M
