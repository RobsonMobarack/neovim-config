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
- nvim-dap and nvim-dap-ui with configurations for Rust, C/C++, Java, Python, Bash and Lua (OSV). See known limitations below.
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
after/ftplugin/rust.lua           # Rust buffer shortcuts and save hook
plugin/toolchain_check.lua        # :ToolchainCheck command
lua/
  core/
    platform.lua                  # OS and architecture detection
    utils.lua                     # Protected module loading
  config/
    options.lua                   # Editor options, filetypes and providers
    keymaps.lua                   # Global keymaps and compile/run shortcut
    autocmds.lua                  # LspAttach and buffer-local mappings
    bootstrap.lua                 # Lazy bootstrap
    diagnostics.lua               # Diagnostic display and summary command
    health.lua                    # :checkhealth config
    cargo.lua                     # Cargo tasks
    rust_format.lua               # Per-crate format-on-save preferences
    toolchain_check.lua           # Compile and run temporary programs
    dap/mason.lua                 # Adapter installation and handlers
    dap/python.lua                # Python adapter and project interpreter
    dap/osv.lua                   # Lua attach configuration
    dap/cpp.lua                   # C and C++ launch profiles
    dap/ui.lua                    # Debug UI and session listeners
    dap/keymaps.lua               # Shared debugger controls and Java bindings
    dap/codelldb.lua              # Native debugging and Cargo artifact selection
    lsp/
      clangd.lua                  # C/C++ language server
      codebook.lua                # Code-aware spelling diagnostics
      eslint.lua                  # ESLint language server
      java.lua                    # JDTLS initialization and workspaces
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

`init.lua` loads editor options, diagnostics, providers, keymaps, LSP autocommands and the Lazy bootstrap before passing the ordered specification list from `lua/plugins/init.lua` to Lazy. Compile/run mappings and the floating-window override follow plugin setup.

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
| Angular | `angularls` |
| HTML | `html`, `emmet_ls` (where applicable) |
| CSS / SCSS | `cssls`, `cssmodules_ls` (where applicable) |
| ESLint projects | `eslint` |
| C / C++ | `clangd` |
| CMake | `cmake` |
| Java | `jdtls` (external installation) |
| Python | `pyright` |
| Go | `gopls` |
| Rust | `rust_analyzer` |
| Bash | `bashls` |
| JSON / YAML | `jsonls`, `yamlls` |
| Docker | `dockerls`, `docker_compose_language_service` |
| Spelling in selected filetypes | `codebook` |

Mason LSPConfig manages the 19 servers in `lua/plugins/lsp.lua`. A server attaches only when its filetype, root and runtime conditions are met. Tree-sitter also installs parsers for SQL, Markdown and other configured filetypes; parser support does not imply an LSP or formatter is configured.

### TypeScript tests

If Vitest globals such as `it` and `expect` are reported as unknown despite successful project type checking, inspect the application and test `tsconfig` files and their references. This is a project configuration issue, not necessarily a Neovim or ESLint failure. Do not hide TypeScript diagnostics globally to work around it.

### Java

The current JDTLS launcher discovery supports the existing Windows Scoop layout and attempts standard installations on other systems. It uses a workspace name derived from the project root and a hash of its normalized path. The Java Test and Java Debug Adapter extensions come from Mason; two non-OSGi JARs are excluded from the Java Test bundles. Extension compatibility and optional Lombok handling still require verification (see below).

### Python debugging

Open a Python file and run `:DapPythonInfo`. Mason provides the Python interpreter
that hosts debugpy. The file launch profiles choose a project interpreter at launch.
Starting from the file directory, each level checks `.venv` then `venv` before
stopping at a Python project marker or Git root. The first match wins. Otherwise
the resolver checks VIRTUAL_ENV, CONDA_PREFIX and PATH. The working directory
is the matching directory, project boundary or file directory, in that order.
Use trusted environments. A project interpreter executes code when debugging.
This setting leaves Pyright and the shell environment unchanged.

Windows file launches use the internal debug console with output redirection.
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

The F5 shortcut is currently intended for simple C files; its shell and path handling has known limitations. It is not a general CMake or Rust build command.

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
- The Java Test OSGi conflict was observed before a JDTLS upgrade; successful test debugging after that upgrade is not yet confirmed. Optional Lombok arguments and other installation layouts need review.
- Rust debugging was tested on Windows GNU. C/C++ debugging with the shared adapter still needs validation.
- LuaSnip's optional native regex build, C compile/run shell handling and overlapping format/search keymaps are planned for review.
- Rust debugging currently targets native Cargo binaries. Test harnesses and examples are excluded.

## License

See [LICENSE](LICENSE).
