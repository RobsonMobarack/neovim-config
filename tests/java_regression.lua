-- Run from the repository root. Keep mocks and autocommands isolated.
local tests = {
	"tests/unit/jdtls_runtime_test.lua",
	"tests/unit/jdtls_bundles_test.lua",
	"tests/unit/java_dap_test.lua",
	"tests/unit/java_test_keymaps_test.lua",
	"tests/integration/java_build_test.lua",
}

local failures = 0
for _, path in ipairs(tests) do
	local result = vim.system({
		vim.v.progpath, "--headless", "-u", "NONE", "-i", "NONE", "-n", "-l", path,
	}, { text = true }):wait(60000)
	if result.code ~= 0 or result.signal ~= 0 then
		failures = failures + 1
		print(("FAIL %s (exit %s, signal %s)"):format(path, result.code, result.signal))
		print(result.stdout or "", result.stderr or "")
	else
		print("OK " .. path)
	end
end
assert(failures == 0, ("%d Java regression tests failed"):format(failures))
print(("Java regression: %d/%d OK"):format(#tests, #tests))
