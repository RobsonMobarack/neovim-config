local M = {}

-- A solution-style tsconfig may leave external templates without a project.
-- Open the application's entry point in the same server as the template.
local function attach_entry(client, bufnr)
	local root = client.root_dir
	local ft = vim.bo[bufnr].filetype
	if not root or (ft ~= "htmlangular" and ft ~= "html") then
		return
	end

	local src = vim.fs.joinpath(root, "src")
	local entry = vim.fs.joinpath(src, "main.ts")
	if not vim.fs.relpath(src, vim.api.nvim_buf_get_name(bufnr))
		or vim.fn.filereadable(vim.fs.joinpath(root, "angular.json")) ~= 1
		or vim.fn.filereadable(entry) ~= 1
	then
		return
	end

	-- Let the template finish attaching before triggering TypeScript file events.
	vim.schedule(function()
		if client:is_stopped() or not client.attached_buffers[bufnr] then
			return
		end
		local buf = vim.fn.bufadd(entry)
		if buf <= 0 or client.attached_buffers[buf] then
			return
		end
		vim.fn.bufload(buf)
		if vim.api.nvim_buf_is_loaded(buf) and not client.attached_buffers[buf] then
			vim.lsp.buf_attach_client(buf, client.id)
		end
	end)
end

function M.setup()
	vim.lsp.config("angularls", {
		workspace_required = true,
		on_attach = attach_entry,
	})
end

return M
