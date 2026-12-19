vim.opt.runtimepath:prepend(vim.fn.getcwd())
require("config.lsp.schemas").setup()
local compose = vim.lsp.config.docker_compose_language_service
assert(compose.workspace_required and vim.tbl_contains(compose.filetypes, "yaml"))
local root = vim.fs.joinpath(vim.fn.tempname(), "Example with spaces")
for name, expected in pairs({
	["compose.yaml"] = true,
	["compose.override.yml"] = true,
	["docker-compose.yml"] = true,
	["docker-compose.prod.yaml"] = true,
	["deployment.yaml"] = false,
	["ci.yml"] = false,
	["decompose.yaml"] = false,
	["compose.yaml.bak"] = false,
}) do
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_name(buf, vim.fs.joinpath(root, name))
	local dir
	compose.root_dir(buf, function(path) dir = path end)
	assert((dir ~= nil) == expected, name)
	if dir then
		assert(vim.fs.normalize(dir) == vim.fs.normalize(root))
	end
	vim.api.nvim_buf_delete(buf, { force = true })
end
local json = vim.lsp.config.jsonls.settings.json
local matched = {}
for _, schema in ipairs(json.schemas) do
	for _, pattern in ipairs(schema.fileMatch) do
		matched[pattern] = schema.url
	end
end
for _, name in ipairs({ "package.json", "tsconfig.json", "tsconfig.*.json", "angular.json", "firebase.json" }) do
	assert(matched[name] and matched[name]:match("^https://"), name)
end
local yaml = vim.lsp.config.yamlls.settings.yaml
assert(yaml.validate and yaml.completion and yaml.hover)
assert(vim.tbl_contains(yaml.schemas.kubernetes, "**/k8s/**/*.yaml"))
for _, patterns in pairs(yaml.schemas) do
	assert(not vim.tbl_contains(patterns, "**/*.yaml"))
end
print("Schema associations and Compose scope: OK")
