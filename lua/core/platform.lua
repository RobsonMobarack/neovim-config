---------------------------------------------------------------
-- Platform detection
---------------------------------------------------------------

local M = {}

local os_info = vim.uv.os_uname()

M.name = os_info.sysname
M.arch = os_info.machine

M.is_windows = M.name == "Windows_NT"
M.is_linux = M.name == "Linux"
M.is_macos = M.name == "Darwin"

return M
