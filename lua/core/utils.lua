-- Shared utility functions.

local M = {}

--- Tries to require a Lua module safely.
--- Returns nil if it fails instead of throwing an error.
function M.safe_require(name)
	local ok, mod = pcall(require, name)
	if not ok then
		return nil
	end
	return mod
end

return M
