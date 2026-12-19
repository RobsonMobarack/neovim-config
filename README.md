# My Personal Neovim Configuration

A modular, personal Neovim configuration for development on Windows, Linux and macOS. It favors native Neovim APIs, reproducible plugin revisions and explicit language-specific configuration.

> Under active development. The modular configuration has been exercised on Windows 11 with Neovim 0.12.5. Linux and macOS are target platforms, but their end-to-end validation is still pending.

## Features

- Native LSP configuration using `vim.lsp.config()` and Mason for language servers and development tools.
- Blink.cmp and LuaSnip for completion and snippets, plus Neogen for documentation generation.
- Tree-sitter highlighting, indentation and folding; custom filetype detection for Angular templates.
- Telescope and FzfLua for navigation and search; Neo-tree for file exploration; Trouble for diagnostics and lists.
- Gruvbox, transparency and rounded floating windows.
- none-ls formatting on save with Prettierd (or Prettier fallback) and StyLua. Markdown is excluded from the Prettier source.
- nvim-jdtls with project-specific workspaces, optional Lombok discovery, and Java debug/test extensions.
- nvim-dap and nvim-dap-ui with configurations for Rust, C/C++, Java, Python, Bash (Linux and macOS) and Lua (OSV). See known limitations below.
- Neogit and Diffview for Git workflows.
- Avante.nvim (personal fork) for optional AI-assisted development using environment variables for provider credentials.

## Requirements

Use Neovim **0.12 or newer**. Install Git, curl and tar and use a Nerd Font for the UI. For search, install ripgrep (`rg`), fd (or `fdfind`) and fzf.

Tree-sitter parser installation requires a compatible `tree-sitter` CLI and native build tools. Mason packages may require additional archive tools, language runtimes or package managers. Install only the toolchains needed for your projects.

| Workflow | External tools |
| --- | --- |
| Native compilation | C/C++ compiler, make as needed; CMake/Ninja for CMake projects |
| JavaScript/TypeScript | Node.js and npm |
| Python | Python, pip and venv support |
| Java | JDK compatible with your JDTLS release, JDTLS on PATH; Maven or Gradle/wrapper as appropriate |
| Go | Go toolchain |
| Rust | Rustup, rustc, Cargo, rust-src, rustfmt and Clippy; rust-analyzer via Mason |
| Windows archives/builds | PowerShell and 7-Zip as needed |
| Linux/macOS archives | unzip as needed |

A tool's presence on PATH is not proof that its version or compiler environment is compatible. Use `:checkhealth config` to inspect the tools detected by this configuration.

## Installation

Close Neovim first and back up any existing configuration to an unused destination. The following examples assume the default application name (`nvim`) and standard directories. If `NVIM_APPNAME` or XDG variables are customized, use the paths reported by `vim.fn.stdpath()` instead.

### Windows (PowerShell)

```powershell
$config = Join-Path $env:LOCALAPPDATA 'nvim'
if (Test-Path -LiteralPath $config) {
    Move-Item -LiteralPath $config -Destination "$config.bak-$(Get-Date -Format yyyyMMdd-HHmmss)" -ErrorAction Stop
}
git clone https://github.com/RobsonMobarack/neovim-config.git $config
nvim
```

### Linux and macOS (POSIX shell)

```sh
config="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
if [ -e "$config" ]; then
    mv "$config" "$config.bak-$(date +%Y%m%d-%H%M%S)" || exit 1
fi
git clone https://github.com/RobsonMobarack/neovim-config.git "$config"
nvim
```

These commands do not delete the existing Neovim data directory. To install a specific development branch, add `--branch <branch-name>` to the clone command, provided that branch is available on the remote.

On first launch, the bootstrap installs lazy.nvim if necessary. The plugin manager installs missing plugins, and Mason installs configured servers/tools when its setup runs (including when opening a file). Allow these operations to finish and restart Neovim if necessary. `:Lazy restore` restores plugin revisions from the tracked `lazy-lock.json`; this file does not pin external Mason packages, compilers or the first bootstrap clone of Lazy itself.

Run these commands **inside Neovim**:

```vim
:checkhealth config
:checkhealth lazy
:checkhealth mason
:checkhealth nvim-treesitter
```

For active LSP clients, open a source file in a real project and run:

```vim
:checkhealth vim.lsp
```

## Repository layout

```text
init.lua                          # Entry point and initialization order
lazy-lock.json                    # Plugin revisions
.gitattributes                    # Cross-platform line endings
Neovim Cheat Sheet.md             # Keymaps and commands
after/ftplugin/{c,cpp}.lua        # Native buffer shortcuts and commands
after/ftplugin/java.lua           # Buffer-local JavaBuild command
after/ftplugin/rust.lua           # Rust buffer shortcuts and save hook
plugin/toolchain_check.lua        # :ToolchainCheck command
tests/integration/cpp_build_test.lua  # C and C++ build integration tests
lua/
  core/
    platform.lua                  # OS and architecture detection
    utils.lua                     # Protected module loading
  config/
    options.lua                   # Editor options, filetypes and providers
    keymaps.lua                   # Global keymaps
    autocmds.lua                  # LspAttach and buffer-local mappings
    bootstrap.lua                 # Lazy bootstrap
    diagnostics.lua               # Diagnostic display and summary command
    health.lua                    # :checkhealth config
    java/project.lua              # Maven and Gradle root and wrapper selection
    java/build.lua                # Asynchronous project tasks and compiler diagnostics
    cargo.lua                     # Cargo tasks
    rust_format.lua               # Per-crate format-on-save preferences
    cpp/init.lua                  # C and C++ buffer commands and keymaps
    cpp/build.lua                 # Build lifecycle, execution and diagnostics
    cpp/compiler.lua              # Compiler discovery and single-file commands
    cpp/cmake.lua                 # Project roots, CMake File API and Ninja
    toolchain_check.lua           # Compile and run temporary programs
    mason.lua                     # Platform-specific server, adapter and tool lists
    dap/mason.lua                 # Adapter installation and handlers
    python.lua                    # Shared Python interpreter discovery
    dap/python.lua                # Python adapter and launch profiles
    dap/osv.lua                   # Lua attach configuration
    dap/cpp.lua                   # C and C++ launch profiles
    dap/ui.lua                    # Debug UI and session listeners
    dap/java_tests.lua            # Java test launch modes and JUnit Quickfix cleanup
    dap/keymaps.lua               # Shared debugger controls and Java bindings
    dap/codelldb.lua              # Native debugging and Cargo artifact selection
    lsp/
      schemas.lua                 # JSON and YAML schemas and Compose detection
      cmake.lua                   # CMake function and macro navigation
      lua.lua                     # LuaLS workspace policy for lazydev
      clangd.lua                  # C/C++ language server
      codebook.lua                # Code-aware spelling diagnostics
      eslint.lua                  # ESLint language server
      pyright.lua                 # Per-workspace Python selection
      java.lua                    # JDTLS initialization and workspaces
      jdtls_bundles.lua           # Java Debug and Java Test extension discovery
      jdtls_runtime.lua           # JVM command, Eclipse launcher and Lombok
      rust_analyzer.lua           # Rust language server and Clippy
  plugins/
    init.lua                      # Explicit ordered composition of specs
    ai.lua
    completion.lua
    debugging.lua
    editor.lua
    formatting.lua
    git.lua
    lsp.lua                       # Mason and native LSP orchestration
    navigation.lua
    treesitter.lua
    ui.lua
```

### Initialization and conventions

`init.lua` loads editor options, diagnostics, providers, keymaps, LSP autocommands and the Lazy bootstrap before passing the ordered specification list from `lua/plugins/init.lua` to Lazy. The floating-window override follows plugin setup. Native shortcuts load per buffer.

- Put reusable, plugin-independent helpers in `lua/core/`.
- Keep editor-wide settings in `lua/config/` and plugin specs in `lua/plugins/`.
- Configure individual language servers in `lua/config/lsp/`, before Mason enables them.
- Preserve the independent Java initialization path through nvim-jdtls and its Java FileType event. Do not also enable JDTLS through Mason LSPConfig.
- Use `vim.fn.stdpath()`, `vim.fs.joinpath()` and `vim.uv` for portable filesystem operations where applicable.
- Keep personal experiments, credentials and generated files out of commits.

## Language support

| Language or workflow | Configured server |
| --- | --- |
| Lua | `lua_ls` |
| TypeScript / JavaScript | `ts_ls` |
| Angular | `angularls` requires an ancestor `angular.json` or `nx.json`. For templates under `src/` in Angular CLI workspaces, it loads `src/main.ts` when present in a hidden buffer to resolve project references. |
| HTML | `html`, `emmet_ls` (where applicable) |
| CSS / SCSS | `cssls`, `cssmodules_ls` (where applicable) |
| ESLint projects | `eslint` |
| C / C++ | `clangd` |
| CMake | `cmake` |
| Java | `jdtls` (external installation) |
| Python | `pyright` |
| Go | `gopls` |
| Rust | `rust_analyzer` |
| Bash | `bashls` on Linux and macOS |
| JSON / YAML | `jsonls`, `yamlls` |
| Docker | `dockerls`, `docker_compose_language_service` |
| Spelling in selected filetypes | `codebook` |

Edit the installation lists in `lua/config/mason.lua`.

- `mason-lspconfig` installs and enables 18 servers on Windows and 19 on Linux and macOS. JDTLS remains external.
- `mason-nvim-dap` installs the listed adapters only. These are Python (debugpy), CodeLLDB and, outside Windows, Bash.
- `mason-tool-installer` handles Prettier, Prettierd, StyLua, Java Debug and Java Test.

Changing a list leaves existing packages on disk. A server attaches only when its filetype, root and runtime conditions are met. Tree-sitter also installs parsers for SQL, Markdown and other configured filetypes; parser support does not imply an LSP or formatter is configured.

### JSON, YAML and Compose

`lua/config/lsp/schemas.lua` configures the existing servers without adding a plugin.
On Windows, `jsonls` and `yamlls` prefer project-local executables, then run the
Mason-installed JavaScript entry points directly with Node to avoid access errors
observed with the command wrappers. They fall back to PATH if Node or the entry
point is missing. Linux and macOS retain nvim-lspconfig's launch commands.

The servers fetch public schemas over HTTPS. Initial downloads can take time.
If validation fails, inspect the diagnostic for a download error before changing the document.

| File | Schema |
| --- | --- |
| `package.json`, `tsconfig.json`, `tsconfig.*.json` | SchemaStore |
| `angular.json`, `firebase.json` | Angular CLI and Firebase Tools |
| `.github/workflows/*.yml` or `*.yaml` | GitHub Actions workflow |
| YAML in `k8s/` or `kubernetes/`, or ending in `.k8s.yml` or `.k8s.yaml` | Kubernetes version selected by the YAML server |
| `compose` or `docker-compose`, optionally followed by a dot and a variant, with a YAML extension | Compose Specification |

YAML associations are explicit. Automatic YAML catalog lookup is disabled.
Use a YAML language server schema modeline for other layouts or custom resources.
Compose keeps YAML support for completion and validation. Its dedicated server attaches only to matching filenames.
Dockerfiles continue to use `dockerls`. Use `K` on a property to see available documentation.


### ESLint

In buffers with an attached ESLint client, run `:LspEslintFixAll` to apply
available fixes. Review the edits before saving. The command and project
detection come from nvim-lspconfig. ESLint formatting is disabled so lint
fixes stay separate from the existing none-ls format-on-save workflow.

### TypeScript tests

If Vitest globals such as `it` and `expect` are reported as unknown despite successful project type checking, inspect the application and test `tsconfig` files and their references. This is a project configuration issue, not necessarily a Neovim or ESLint failure. Do not hide TypeScript diagnostics globally to work around it.

### Lua workspaces

LuaLS uses its own defaults for ordinary scripts and applications. Lazydev adds
LuaJIT and the Neovim API in the Neovim configuration directory and in plugin
roots containing a `lua/` directory plus either a `plugin/` directory or a
project name matching `*.nvim` or `nvim-*`. For other layouts, place an empty
`.lazydev` file at an existing LuaLS root (for example, the Git root).

A root-level `.luarc.json` or `.luarc.jsonc` takes precedence and disables
automatic Neovim libraries. Set the runtime there when targeting a specific
Lua version. Files without a detected workspace keep ordinary LuaLS settings.
Set `vim.g.lazydev_enabled = false` before loading lazydev to disable it.

### Standalone Lua scripts

In a Lua buffer, save and press `F5` or run `:LuaRun` to execute the current
file in a terminal split with interactive input. The working directory is the
script directory so relative module paths work even when editing from elsewhere.
The command uses `lua` from PATH or `vim.g.lua_interpreter` (executable name or
absolute path). It refuses unsaved changes. Use `:luafile %` for scripts that
need the current Neovim instance.

Interpreter selection is independent of LuaLS. For Lua 5.5 projects, add
`"runtime.version": "Lua 5.5"` to the project's `.luarc.json` object.
Check formatter support before relying on version-specific syntax.

### Lua debugging with OSV

Use two separate Neovim processes. In the instance running the Lua code, press
`<leader>ds` to start OSV on `127.0.0.1:8086`. In the debugger, open the same
Lua file, set a breakpoint with `<leader>db` and press `<leader>dl`. Run the
code in the first instance. Use F9 to continue in the debugger. Only debug
trusted code and close the target instance when finished.

To use a different port, set `vim.g.osv_port = 9090` in both instances before
starting or attaching. The default profile and both mappings share this setting.
Explicit adapter host and port settings still take precedence.

From the configuration root, run the isolated checks and the two-instance test.
The latter requires nvim-dap and OSV under the default lazy.nvim installation
directory and uses a temporary local port.

```sh
nvim --headless -u NONE -i NONE -n -l tests/unit/osv_test.lua
nvim --headless -u NONE -i NONE -n -l tests/integration/osv_attach_test.lua
```

### Java

The current JDTLS launcher discovery supports the existing Windows Scoop layout and attempts standard installations on other systems. It uses a workspace name derived from the project root and a hash of its normalized path. JDTLS starts on the first Java buffer. The runtime uses Java from PATH and the newest readable stable Lombok binary in the default local Maven repository, falling back to Mason lombok-nightly. Lombok is optional. To enable protocol logging for troubleshooting, set `vim.g.jdtls_debug_log = true` before opening the first Java file and restart Neovim without this setting afterwards.

JDTLS loads Java Debug and Java Test from Mason's configured installation directory. The test runner and JaCoCo agent stay on disk outside the bundle list. Keep the bundled JUnit versions together. When JDTLS requests synchronization, the client returns only newly discovered JAR paths. Restart JDTLS after replacing a JAR in place or removing an extension.

Press F9 after project import. The nvim-jdtls provider discovers main classes on demand. The pinned version allows two seconds for discovery. If it times out, wait for the Java build to finish and retry. Running `:JdtUpdateDebugConfig` switches to a static list for the rest of the session.

On Windows, nvim-jdtls launches use `internalConsole` by default as a precaution after intermittent crashes at the end of debug sessions. Inspect output with `:DapToggleRepl`. For programs that read stdin, set `vim.g.java_dap_integrated_terminal = true` before loading the first Java buffer. Other platforms keep plugin defaults. Automatic Hot Code Replace requests class redefinition after a build completes.

In Java test buffers, use `<leader>jt` (class) or `<leader>jn` (nearest method) to debug. Use `<leader>jT` or `<leader>jN` to run without breakpoints. Both modes use the Java adapter. Check `:DapToggleRepl` for results and `:copen` for failure locations. After a successful rerun, matching method entries are removed from the unchanged `jdtls-tests` list for that buffer. This relies on the pinned nvim-jdtls reporter's method-name prefix.

In a Java buffer, use `:JavaBuild info` to check the build root and executable. Save changes before starting a task. Only run builds in trusted projects. Commands run asynchronously from the detected root, one at a time per root. The JDTLS workspace and incremental build shortcut stay independent.

| Command | Maven | Gradle (Java plugin) |
| --- | --- | --- |
| `:JavaBuild compile` | compile | classes |
| `:JavaBuild test` | test | test |
| `:JavaBuild build` | package | build |
| `:JavaBuild clean` | clean | clean |

Project wrappers take priority over PATH. Windows uses `mvnw.cmd` or `gradlew.bat`. Unix wrappers must be executable. Gradle uses the nearest settings file or the nearest build script if no settings file exists. Maven follows ancestor POMs up to a wrapper or the Git boundary. This heuristic does not parse module membership. Set `vim.b.java_build_root` to an absolute directory for nested independent builds. Mixed descriptors in the same directory are rejected. Standalone files still use JDTLS and F9.

JDTLS can update Maven class files before Maven checks timestamps. If Maven reports “Nothing to compile”, a successful incremental build may have skipped javac. Use `:JavaBuild! compile`, `:JavaBuild! test` or `:JavaBuild! build` to run the project's clean task first in the same invocation. This removes generated outputs across the selected build root and runs any configured clean hooks. Check `:JavaBuild info` first. Avoid cleaning during debugging.

Compiler failures open Quickfix. Repeated errors with the same file, position and message appear once. The full log preserves repetitions. Use `:JavaBuild log` in a Java buffer for the last completed task's captured output. Run `nvim --headless -u NONE -i NONE -n -l tests/integration/java_build_test.lua` from the configuration root to exercise temporary wrapper scripts and Quickfix without downloading build tools.

Run the four Java unit tests and the build integration test from the configuration root with `nvim --headless -u NONE -i NONE -n -l tests/java_regression.lua`. Each test runs in a separate Neovim process. The suite uses temporary fixtures and needs no network, JDK, or plugins. It does not launch a real language server or debugger.

### Python debugging

Open a Python file and run `:DapPythonInfo`. Mason provides the Python interpreter
that hosts debugpy. The file launch profiles choose a project interpreter at launch.
Starting from the file directory, each level checks `.venv` then `venv` before
stopping at a Python project marker or Git root. The first match wins. Otherwise
the resolver checks VIRTUAL_ENV, CONDA_PREFIX and PATH. The working directory
is the matching directory, project boundary or file directory, in that order.
Use trusted environments. A project interpreter executes code when debugging.
Pyright uses the same resolver starting at the LSP workspace root. An explicit
`python.pythonPath` takes precedence. Pyright may run Python to locate imports.
For a local environment that is not already active, Neovim asks once per
interpreter path per session. Declining or running headless leaves that local
interpreter unset. The choice only affects Pyright. The shell stays unchanged.
Use `:DapPythonInfo` to compare `python` (debug target) and `pyright` (path sent
to the server). Projects with nested environments can have different paths
because the debugger resolves from the current file. Restart Neovim after
creating or changing an environment.

Windows file launches use the internal debug console with output redirection.
In this mode the debugpy adapter runs with `detached = false` to avoid a separate console window.
For interactive stdin, set `vim.g.dap_python_terminal = true` before loading
dap-python. Linux and macOS keep the plugin console defaults.

On Windows, local Python launches allow 10 seconds for initialization.
A temporary workaround for nvim-dap `844fb68` gives debugpy one second
after stdin closes before interrupting a running adapter. It loads an
adjusted copy of `dap.session` in memory and checks source lines at startup.
Check `:DapPythonInfo` for `shutdown = "loaded"` after launching.
If the layout changes, the original plugin loads with a warning.
Set `vim.g.dap_python_grace = false` before lazy setup to disable the workaround.

### Rust

Install the Rust toolchain using Rustup and add the following components for the toolchain used by your project:

```sh
rustup component add rust-src rustfmt clippy
```

Mason installs `rust-analyzer` and CodeLLDB. Tree-sitter provides Rust and TOML parsers.
Clippy checks saved files. Use `Space f` for manual formatting and `Space rf` for a read-only Cargo formatting check.

Use `:RustFormatOnSave on` in a Rust buffer to format that buffer on save through rust-analyzer.
The setting applies to all Rust files under the same nearest Cargo manifest. It defaults to off.
Use `Space ra` to toggle it or `:RustFormatOnSave status` to see the selected root and state.
Preferences are stored in the Neovim state directory and survive restarts on this machine.

Set a breakpoint with `Space db` and press F9 to build and debug a native Cargo binary.
See the cheat sheet for additional Cargo commands and debugger controls.

Open a Cargo project to activate the server. Use `:LspCargoReload` (provided by the pinned LSPConfig revision) if Cargo workspace metadata needs reloading. Run `cargo check`, `cargo test`, `cargo run` and `cargo doc --open` from the project directory.

### AI provider configuration (optional)

Avante uses the personal fork declared in `lua/plugins/ai.lua`. Configure credentials outside the repository using `GEMINI_API_KEY`, `OPENROUTER_API_KEY` or `GROQ_API_KEY`, depending on the selected provider. Review provider/model availability and avoid sharing sensitive project data without authorization.

## Keymaps and daily use

The leader key is `Space`. See [Neovim Cheat Sheet](Neovim%20Cheat%20Sheet.md) for the full mapping reference.

| Key / command | Action |
| --- | --- |
| `Space s` | Save |
| `Space ee` | Neo-tree |
| `Space ff`, `Space fg` | Telescope files / live grep |
| `Space zf`, `Space zg` | FzfLua files / live grep |
| `Space zk`, `Space zz` | FzfLua keymaps / picker catalog |
| `Space xx`, `Space xb` | Trouble diagnostics / current buffer |
| `Space xe`, `Space xf`, `Space xs` | Errors / line float / summary |
| `Space xl`, `Space xq` | Location list / quickfix |
| `gd`, `K`, `Space rn` | Definition / hover / rename (LSP buffers) |
| `Space f` | Manual LSP formatting (shares a prefix with Telescope) |
| `:DiagnosticSummary` | Diagnostic counts by source |
| `:Lazy` / `:Mason` | Plugin / tool management |

### Building and debugging C and C++

In CMake buffers, `gd` uses LSP definitions when available. Otherwise it uses
ripgrep to find literal `function()` and `macro()` declarations in saved
`CMakeLists.txt` and `*.cmake` files under the CMake project root. Pick a match
if more than one is found. Use `Ctrl+o` to return. The search respects ignore
files, skips `build/` and `CMakeFiles/`, and does not evaluate CMake conditionals
or resolve dynamically generated names. Use `K` for built-in command help.

Use these commands in trusted projects. CMake configuration can run project code.
Check `:CppInfo` for the selected mode, source, root, build directory and compilers.
When clangd is attached, `:CppInfo` also displays its command, reported version
and any fallback flags. On Windows, clangd resolves through Neovim's PATH after
Mason setup. Its query-driver list uses the selected C and C++ driver paths
on local drives, skipping MSVC-style drivers and paths with glob or list
delimiters. Use trusted compiler directories in PATH, CC and CXX.
The query list permits driver discovery when a compile command names that
driver. It does not select the compiler for files without a compile command.

When both Windows drivers are x86_64-w64-mingw32-prefixed Clang drivers,
clangd uses a MinGW fallback target for files without a compile command.
Neovim leaves the user-wide `%LOCALAPPDATA%\clangd\config.yaml` untouched.
Older versions could create a global MinGW target there. Review it before
testing other targets, since existing user settings still apply.

The current buffer is saved automatically. Save other modified files first.

- `:CppBuild` builds with debug symbols. Compiler failures open Quickfix.
- `:CppRun` (F5) builds and runs in a terminal.
- `:CppDebug` (F9) builds and launches CodeLLDB or continues the active session.
- Append `!` to any of these commands or `:CppInfo` to force single-file mode.
- `:CppStop` cancels pending launches and stops direct build processes started
  from this buffer. Child tools may finish separately. Use `Space dq` to end debugging.

On Windows, C/C++ launches from this configuration use the CodeLLDB debug
console to avoid a crash observed during integrated terminal teardown.
Use `:DapToggleRepl` to inspect output. On Windows, a program may write to the
adapter pipes instead of sending DAP output events. At exit, the configuration
reads up to the last 64 KiB per stream from the current nvim-dap CodeLLDB logs
when that stream had no DAP output. Adapter messages may also appear. Output
from separate streams can appear out of order. Interactive stdin is unavailable
in this mode. Use F5 to run programs that read from the keyboard without
debugging. Other platforms keep the adapter default.

Separate build directories can compile concurrently. Each process has a 120-second
timeout by default. Set `vim.g.cpp_build_timeout_ms` to adjust it. Generated files
use a cache per source or project and compiler pair under Neovim's cache directory.

CMake exports `compile_commands.json` into the build cache. In a trusted
project, run `:CppBuild` once and again after changing CMake settings.
When the database appears or changes, Neovim restarts the managed clangd
client for that root and reattaches its buffers. Databases above 8 MiB use
size and modification time to detect changes. Opening a file alone never
runs CMake. The cached database is reused on later visits.
`:CppInfo` shows the database passed to clangd, or `automatic discovery`
when clangd chooses its own settings. A root-level `compile_commands.json`,
`compile_flags.txt` or `build/compile_commands.json` takes precedence over
the cache. Files with several compile commands still use clangd's selection.

Within Git, the outermost ancestor with CMakeLists.txt up to the repository root
wins. Outside Git, the closest one wins. Select a specific project with
`:let b:cpp_root = 'D:/path/to/project'` and clear it with `:unlet! b:cpp_root`.
CMake (3.14+) and Ninja configure a Debug build. The CMake File API provides
executable names and paths. Choose a target when several exist. CMake checks
the languages enabled by the project. Existing presets, build trees and
cross-compilation settings are not imported. Use `:DapContinue` to pick a
prebuilt executable manually when no debugger is active.

Without a CMake project, the current source is built independently. Programs
start in the project root or source directory. CC and CXX accept executable paths
without flags. Windows x64 prefers LLVM-MinGW prefixed Clang drivers after
overrides. Other candidates are Clang, GCC and the system cc/c++ drivers.
Discovery checks executable availability. Run the integration test to check linking.
The separate `:ToolchainCheck` still probes the default environment.

From the configuration root, run the five build cases in a fresh Neovim process.
The test uses the real filetype loader, compilers, CMake, Ninja and generated
binaries. It substitutes the target picker and debugger endpoint. Validate
breakpoints separately with F9.

```sh
nvim --headless -u NONE -i NONE -n -l tests/integration/cpp_build_test.lua
```

## Maintenance and validation

From the configuration directory, check Lua syntax without executing plugin setup:

```sh
nvim --headless -u NONE -i NONE -n -c "lua assert(loadfile('init.lua')); for _, f in ipairs(vim.fn.glob('lua/**/*.lua', true, true)) do if vim.fs.basename(f) ~= 'command_tracker.lua' then assert(loadfile(f)) end end; print('Lua syntax: OK')" -c "qa!"
```

Check the plugin composition (27 top-level specs at this stage):

```sh
nvim --headless -c "lua assert(#require('plugins') == 27); print('Plugin specifications: OK')" -c "qa!"
```

Run the health checks, test real projects for the languages you use, and review `git diff --check` before committing. Headless startup and syntax checks are useful but do not replace functional validation.

Use `:Lazy update` deliberately and review the lockfile diff. To avoid mixing changes, update plugins separately from structural refactoring.

## Known limitations and planned work

- Linux and macOS end-to-end validation and CI are pending.
- Codebook 0.4.1 has reproduced dictionary download failures outside Neovim on the tested Windows setup; cached spelling checks can still work.
- A Prettierd daemon has been observed holding the Windows LSP log open after Neovim exits. The cause of the retained file handle is not yet established.
- JUnit Jupiter class and method debugging were verified on Windows with Maven, Scoop JDTLS and Mason Java Test. Other installation layouts still need verification.
- Rust debugging was tested on Windows GNU. A mixed C/C++ CMake project was tested on Windows with Ninja and CodeLLDB, including stepping from C++ into C.
- LuaSnip's optional native regex build, and overlapping format/search keymaps are planned for review.
- Rust debugging currently targets native Cargo binaries. Test harnesses and examples are excluded.

## License

See [LICENSE](LICENSE).
