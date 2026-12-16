local cargo = require("config.cargo")
local undo = {}
for key, action in pairs(cargo.keys) do
	local lhs = "<leader>r" .. key
	local name = action
	vim.keymap.set("n", lhs, function()
		cargo.run(name)
	end, { buffer = true, desc = "Cargo " .. name })
	table.insert(undo, "silent! nunmap <buffer> " .. lhs)
end
for _, lhs in ipairs({ "<leader>dr", "<leader>dc", "<F9>" }) do
	vim.keymap.set("n", lhs, cargo.debug, { buffer = true, desc = "Rust: Build and debug / continue" })
	table.insert(undo, "silent! nunmap <buffer> " .. lhs)
end
vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. " | " or "") .. table.concat(undo, " | ")
