local M = {}
local windows = vim.fn.has("win32") == 1

local function execute(dir, args, stage)
	local result = vim.system(args, { cwd = dir, text = true, timeout = 30000 }):wait()
	if result.code ~= 0 or result.signal ~= 0 then
		local details = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
		error(("%s (exit %s, signal %s)\n%s"):format(stage, result.code, result.signal, details:sub(1, 1500)), 0)
	end
	return vim.trim(result.stdout or "")
end

local function write(dir, name, lines)
	assert(vim.fn.writefile(lines, vim.fs.joinpath(dir, name)) == 0, "Cannot write " .. name)
end

local function resolve(names)
	for _, name in ipairs(names) do
		local path = vim.fn.exepath(name)
		if path ~= "" then return path end
	end
	error("Executable unavailable: " .. table.concat(names, ", "), 0)
end

local function verify(output)
	if output ~= "42" then error("Expected 42, received " .. output:sub(1, 200), 0) end
end

local function native(dir, cpp, log)
	local override = vim.env.CXX
	if not cpp then override = vim.env.CC end
	local defaults = cpp and { "clang++", "g++", "c++", "cl" } or { "clang", "gcc", "cc", "cl" }
	local compiler = resolve(override and override ~= "" and { override } or defaults)
	log("Compiler: " .. compiler)
	local source = cpp and "probe.cpp" or "probe.c"
	write(dir, source, cpp and {
		"#include <iostream>", "int main() { std::cout << 42 << std::endl; }",
	} or {
		"#include <stdio.h>", "#include <stdlib.h>", 'int main(void) { puts("42"); return 0; }',
	})
	local exe = windows and "probe.exe" or "probe"
	local base = vim.fs.basename(compiler):lower():gsub("%.exe$", "")
	local args = { compiler, source, "-o", exe }
	if base == "cl" or base == "clang-cl" then
		args = { compiler, "/nologo", "/EHsc", source, "/Fe" .. exe }
	elseif base == "zig" then
		table.insert(args, 2, cpp and "c++" or "cc")
	end
	execute(dir, args, "Compile/link")
	verify(execute(dir, { vim.fs.joinpath(dir, exe) }, "Run"))
end

local function dll(dir, log)
	local compiler = resolve({ "x86_64-w64-mingw32-clang" })
	log("Compiler: " .. compiler)
	write(dir, "probe.c", {
		"#include <stdlib.h>", "#include <stdio.h>", "__declspec(dllexport) int answer(void) { return 42; }",
	})
	execute(dir, { compiler, "--target=x86_64-w64-windows-gnu", "-shared", "probe.c", "-o", "probe.dll" }, "DLL link")
	assert(vim.fn.getfsize(vim.fs.joinpath(dir, "probe.dll")) > 0, "Missing DLL")
end

local function rust(dir, log)
	local cargo = resolve({ "cargo" })
	log("Cargo: " .. cargo)
	log(execute(dir, { resolve({ "rustc" }), "-vV" }, "Rust version"))
	write(dir, "Cargo.toml", {
		"[package]", 'name = "nvim_toolchain_probe"', 'version = "0.1.0"', 'edition = "2021"',
		"[[bin]]", 'name = "probe"', 'path = "main.rs"',
	})
	write(dir, "main.rs", { 'fn main() { println!("{}", 21 * 2); }' })
	verify(execute(dir, { cargo, "run", "--offline", "--quiet", "--target-dir", "target" }, "Cargo build/run"))
end

function M.run()
	local report, failures = {}, 0
	local function log(line) table.insert(report, line) end
	local function probe(label, check)
		local dir = vim.fn.tempname() .. " native probe"
		log("[" .. label .. "]")
		if vim.fn.mkdir(dir, "", 448) ~= 1 then
			failures = failures + 1
			log("FAIL: Cannot create " .. dir)
			return
		end
		local ok, err = pcall(check, dir, log)
		if not ok then failures = failures + 1 end
		log(ok and "OK" or ("FAIL: " .. tostring(err)))
		if vim.fn.delete(dir, "rf") ~= 0 then
			log("Cleanup incomplete: " .. dir)
		end
	end
	probe("C", function(dir, out) native(dir, false, out) end)
	probe("C++", function(dir, out) native(dir, true, out) end)
	if windows and vim.fn.executable("x86_64-w64-mingw32-clang") == 1 then
		probe("LLVM-MinGW x64 DLL", dll)
	end
	probe("Rust / Cargo", rust)
	log(("Failed checks: %d"):format(failures))
	vim.api.nvim_echo({ { table.concat(report, "\n") } }, true, {})
	return failures
end

return M
