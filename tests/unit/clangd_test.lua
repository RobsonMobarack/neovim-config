-- Neovim -l runs this test in an isolated process without starting a server.
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local config
local paths = { clangd = "C:/Mason/bin/clangd.EXE" }
local platform = { is_windows = true, arch = "x86_64" }
package.loaded["core.platform"] = platform
vim.env.CC, vim.env.CXX = nil, nil
vim.fn.exepath = function(name) return paths[name] or "" end
vim.lsp.config = function(name, value)
	assert(name == "clangd")
	config = value
end
local function setup()
	package.loaded["config.lsp.clangd"] = nil
	require("config.lsp.clangd").setup({})
	assert(config.capabilities.offsetEncoding[1] == "utf-16")
	return table.concat(config.cmd, " ")
end

local c = "x86_64-w64-mingw32-clang"
paths[c] = "C:/Program Files/LLVM/" .. c .. ".EXE"
paths[c .. "++"] = "C:/Program Files/LLVM/" .. c .. "++.exe"
local cmd = setup()
assert(config.cmd[1] == paths.clangd)
assert(config.init_options.fallbackFlags[1] == "--target=x86_64-w64-mingw32")
assert(cmd:find("--query-driver=C:/Program Files/LLVM/" .. c .. ".exe," .. paths[c .. "++"], 1, true))
assert(not cmd:find("*", 1, true))
vim.env.CC, vim.env.CXX = "custom", "other"
paths.custom, paths.other = "D:/Tool/bin/gcc.exe", "D:/Tool/bin/g++.exe"
assert(setup():find("--query-driver=D:/Tool/bin/gcc.exe,D:/Tool/bin/g++.exe", 1, true))
assert(not config.init_options)
paths.custom, paths.other = "C:/bad,*/gcc.exe", "C:/bin/clang-cl.exe"
assert(not setup():find("--query-driver", 1, true))
paths.custom, paths.other, paths.clangd = nil, nil, nil
assert(not setup():find("--query-driver", 1, true))
assert(config.cmd[1] == "clangd" and not config.init_options)
platform.is_windows = false
paths.custom = "C:/bin/gcc.exe"
assert(not setup():find("--query-driver", 1, true))
assert(not config.init_options)
print("clangd driver selection and fallback flags: OK")
