-- Lazy.nvim bootstrap.

local M = {}

function M.setup()
	local lazypath = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "lazy.nvim")

	if not vim.uv.fs_stat(lazypath) then
		if vim.fn.executable("git") ~= 1 then
			error("Git is required to bootstrap lazy.nvim")
		end

		local repo = "https://github.com/folke/lazy.nvim.git"

		local result = vim.system({
			"git",
			"clone",
			"--filter=blob:none",
			"--branch=stable",
			repo,
			lazypath,
		}, {
			text = true,
		}):wait()

		if result.code ~= 0 then
			error("Failed to bootstrap lazy.nvim:\n" .. (result.stderr or "Unknown error"))
		end
	end

	vim.opt.rtp:prepend(lazypath)
end

return M
