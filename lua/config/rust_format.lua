-- Per-crate opt-in. Keep preferences outside the project and the Git checkout.
local M = {}
local group = vim.api.nvim_create_augroup("RustFormatOnSave", { clear = true })
local directory = vim.fs.joinpath(vim.fn.stdpath("state"), "rust-format-on-save")

local function preference(buf)
	local root = vim.fs.root(buf, "Cargo.toml")
	if not root then return end
	root = vim.fs.normalize(vim.uv.fs_realpath(root) or root)
	local path = vim.fs.joinpath(directory, vim.fn.sha256(root) .. ".enabled")
	return root, path, vim.fn.filereadable(path) == 1
end

local function warn(message)
	vim.notify(message, vim.log.levels.WARN, { title = "Rust formatting" })
end

function M.set(buf, action)
	local root, path, enabled = preference(buf)
	if not root then return warn("No Cargo.toml above this file") end
	if action == "toggle" then action = enabled and "off" or "on" end
	if action == "on" and not enabled then
		vim.fn.mkdir(directory, "p", 448)
		if vim.fn.writefile({ "enabled" }, path) ~= 0 then return warn("Cannot save preference") end
	elseif action == "off" and enabled then
		if vim.fn.delete(path) ~= 0 then return warn("Cannot remove preference") end
	elseif action ~= "status" and action ~= "" and action ~= "on" and action ~= "off" then
		return warn("Use on, off, toggle or status")
	end
	local state = vim.fn.filereadable(path) == 1 and "ON" or "OFF"
	vim.notify("Rust format on save " .. state .. " — " .. root)
end

local function format(buf)
	local bo = vim.bo[buf]
	if bo.filetype ~= "rust" or bo.buftype ~= "" or not bo.modifiable or bo.readonly then return end
	local _, _, enabled = preference(buf)
	if not enabled then return end
	local clients = vim.lsp.get_clients({ bufnr = buf, name = "rust_analyzer", method = "textDocument/formatting" })
	if #clients ~= 1 then
		return warn("Saving without formatting. Expected one rust-analyzer formatter, found " .. #clients)
	end
	vim.lsp.buf.format({ bufnr = buf, id = clients[1].id, async = false, timeout_ms = 2500 })
end

function M.attach(buf)
	vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
	vim.api.nvim_create_autocmd("BufWritePre", {
		group = group, buffer = buf, desc = "Format opted-in Rust crates",
		callback = function(event)
			local ok, err = pcall(format, event.buf)
			if not ok then warn("Formatting failed. Continuing save. " .. tostring(err)) end
		end,
	})
	vim.api.nvim_buf_create_user_command(buf, "RustFormatOnSave", function(opts)
		M.set(buf, opts.args)
	end, {
		nargs = "?", force = true,
		complete = function() return { "on", "off", "toggle", "status" } end,
		desc = "Manage Rust formatting for this Cargo manifest",
	})
	vim.keymap.set("n", "<leader>ra", function() M.set(buf, "toggle") end,
		{ buffer = buf, desc = "Rust: Toggle format on save" })
end

return M
