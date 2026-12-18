vim.opt.runtimepath:prepend(vim.fn.getcwd())
require("config.lsp.angular").setup()
local config = vim.lsp.config.angularls
assert(config.workspace_required)
local root = vim.fn.tempname() .. " Angular"
local src = vim.fs.joinpath(root, "src")
vim.fn.mkdir(src, "p")
local entry = vim.fs.joinpath(src, "main.ts")
vim.fn.writefile({ "{}" }, vim.fs.joinpath(root, "angular.json"))
local template = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_name(template, vim.fs.joinpath(src, "demo.component.html"))
vim.bo.filetype = "htmlangular"
local client = { root_dir = root, attached_buffers = { [template] = true }, id = 99,
	is_stopped = function() return false end }
local calls = 0
local original = vim.lsp.buf_attach_client
vim.lsp.buf_attach_client = function(buf, id)
	assert(id == client.id and vim.api.nvim_buf_is_loaded(buf))
	assert(vim.fs.normalize(vim.api.nvim_buf_get_name(buf)) == vim.fs.normalize(entry))
	client.attached_buffers[buf] = true
	calls = calls + 1
end
config.on_attach(client, template)
vim.wait(50)
assert(calls == 0)
vim.fn.writefile({ "export {}" }, entry)
config.on_attach(client, template)
config.on_attach(client, template)
vim.wait(100)
assert(calls == 1 and vim.api.nvim_get_current_buf() == template)
vim.lsp.buf_attach_client = original
vim.fn.delete(root, "rf")
print("Angular template entry point: OK")
