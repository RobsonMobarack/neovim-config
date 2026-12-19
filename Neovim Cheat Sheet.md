# **Neovim Cheat Sheet**

**Author:** Robson Mobarack

**Leader Key:** `<Space>` (Spacebar) · **Local Leader:** `\` (backslash)

**Target:** Neovim 0.12+, Windows / Linux / macOS

This reference distinguishes custom configuration mappings, native commands, and plugin defaults. Plugin defaults can vary with version, filetype, and the active window. Commands starting with `:` are entered inside Neovim in Normal mode, not in PowerShell or Bash. `<Space> zf` means press Space, then z, then f.

Use `:FzfLua keymaps` to search the actual loaded mappings and `:verbose nmap <leader>` to inspect their origin. Some lazy-loaded or buffer-local mappings only appear after opening the relevant file or plugin.

**Quick index:** [Custom bindings](#1-custom-bindings-editor--compilation) · [Java](#2-java-development-jdtls--dap) · [Debugging](#3-advanced-debugging--ui-nvim-dap--dap-ui) · [LSP](#4-lsp-language-server-protocol) · [Telescope](#7-search-telescope) · [Diagnostics](#8-diagnostics--symbols-trouble) · [FzfLua](#13-fzflua--fuzzy-navigation-and-search) · [Native editing](#14-native-editing-and-navigation) · [Plugin operations](#15-plugin-and-lsp-operations) · [Health checks](#16-health-checks-and-mapping-discovery) · [Rust](#17-rust-development-rust-analyzer--cargo) · [C/C++](#18-c-and-c-builds)

---

## **1. Custom Bindings (Editor & Compilation)**

Manual shortcuts configured for window management and code execution.

| Keymap | Action | Description |
| :--- | :--- | :--- |
| **\<Space\> s** | `:write` | Saves the current file. |
| **\<Space\> h** | `:noh` | Clears the highlight from the last search. |
| **`<F5>`** | Lua | `:LuaRun` runs the saved file with external Lua in its directory. Use `:luafile %` for Neovim code. |
| **`<F5>`** | C / C++ | Build and run the current file or a CMake executable. |
| **\<C-h/j/k/l\>** | `wincmd` | Moves focus to the left/bottom/top/right window (Linux/Mac only). |

## **2. Java Development (JDTLS & DAP)**

JDTLS registers `jo`, `jt`, `jn`, `jT`, `jN`, `jb` and `jh` in Java buffers. Hot Code Replace requires an active Java session. Test debugging requires working Java Test bundles.

| Keymap | Action (Lua) | Description |
| :--- | :--- | :--- |
| **\<Space\> jo** | `jdtls.organize_imports` | Organizes imports for the current class. |
| **\<Space\> jt** | `jdtls.test_class` | Starts test debugging for the current **class**. |
| **\<Space\> jn** | `jdtls.test_nearest_method` | Starts debugging the test method nearest the cursor. |
| **\<Space\> jT** | `jdtls.test_class` | Runs the test class without stopping at breakpoints. |
| **\<Space\> jN** | `jdtls.test_nearest_method` | Runs the nearest test without stopping at breakpoints. |
| **\<Space\> dr** | `dap.continue` | **Run/Debug:** Starts or continues debugging the main class. |
| **\<Space\> dq** | `dap.terminate` | **Terminate the application** / Java debug session. |
| **\<Space\> jb** | `jdtls.compile` | Requests incremental compilation through JDTLS. |
| **\<Space\> jh** | `session:request` | Requests Hot Code Replace in an active compatible DAP session. |

> [!TIP]
> Press F9 after import to discover main classes. Save a method body change to trigger automatic Hot Code Replace after compilation. Use `<leader>jh` for a manual request.
>
> On Windows, use `:DapToggleRepl` for output. For stdin, launch with `nvim --cmd "lua vim.g.java_dap_integrated_terminal = true" Main.java`. The integrated terminal may crash on exit on some Windows setups.

### Project builds

In a Java buffer, check `:JavaBuild info` before running tasks. Use Tab for completion. `<Space>xx` shows editor diagnostics in Trouble. Use `:copen` for the current Quickfix list and `:cclose` to close it. `:JavaBuild log` opens a separate list with the full output.

| Command | Action |
| --- | --- |
| `:JavaBuild compile` | Compile project sources with Maven or Gradle. |
| `:JavaBuild test` | Run the project test task. |
| `:JavaBuild build` | Run Maven package or Gradle build. |
| `:JavaBuild! compile` | Clean then compile. Use when Maven skips compilation after JDTLS updates classes. |
| `:JavaBuild! test` / `:JavaBuild! build` | Clean then test or build. Removes generated outputs at the selected build root. |
| `:JavaBuild clean` | Run the build tool's clean task in the detected root. |
| `:JavaBuild log` | Open the last completed task's output in Quickfix. |

## **3. Advanced Debugging & UI (nvim-dap & dap-ui)**

Use `Space dr`, `Space dc` or F9 to start or continue. Rust builds through Cargo first. C and C++ build the source or selected CMake target first. `Space dq` terminates the selected session and closes the REPL and debug UI. The OSV controls remain global so a second Neovim instance can attach from any buffer.

| Keymap | Action | What it actually does |
| :--- | :--- | :--- |
| **\<Space\> dt** | **Toggle UI** | Manually opens or closes the Debugger visual panels (Variables, Stack, etc.). |
| **\<Space\> db** | **Toggle Breakpoint** | Toggles a red breakpoint on the line. When the app reaches here, execution freezes. |
| `Space dp` / `Space dB` | **Cond. Breakpoint** | Same as above, but opens an input for you to type an expression (e.g., `i == 10`). It only pauses if true. |
| **\<Space\> dx** | **Clear Breakpoints** | Clears the breakpoints registered with nvim-dap. |
| **`<F9>` / `<Space> dc`** | Start / Continue | Starts a DAP session or resumes execution. |
| **`<Space> ds`** | Start OSV | Starts the local Lua debug server in the target instance (default port 8086). |
| **\<F10\> or \<Space\> do** | **Step Over** | Executes the current line and jumps to the next. If it's a method call, it executes it silently without entering. |
| **\<F11\> or \<Space\> di** | **Step Into** | If the line is a method call in your code, it "enters" that method so you can debug inside it. |
| **\<F12\> or \<Space\> du** | **Step Out (Up)** | If you entered a method by mistake, this instantly executes the rest of it and returns you to the caller. |
| **\<Space\> dl** | **Attach OSV** | Attach from a second Neovim process. Set `vim.g.osv_port` in both processes for a custom port. |

### Python debugging

Open a Python buffer to load the adapter. Run `:DapPythonInfo` to inspect the
Mason host, selected interpreter, source and working directory. Use `Space db`
to set a breakpoint and F9 to select `file`, `file:args`, `attach` or `file:doctest`.
The file launch profiles prefer a local .venv or venv, followed by VIRTUAL_ENV,
CONDA_PREFIX and PATH. Attach connects to an existing process.

On Windows the file profiles send output to the DAP console. Use `:DapToggleRepl`
to inspect output. For programs requiring stdin, start a separate session with
`nvim --cmd "let g:dap_python_terminal = v:true" main.py` to opt into terminal mode.
Use `:DapShowLog` to inspect session failures.

## **4. LSP (Language Server Protocol)**

Commands active when a language server is attached to the buffer.

| Keymap | Action | Description |
| :--- | :--- | :--- |
| **gd** | `buf.definition` | Go to the definition. In CMake, fall back to searching saved function and macro declarations with ripgrep. Return with `Ctrl+o`. |
| **\<C-o\>** | | Go back to the previous location (Navigates back in the jumplist). |
| **\<C-i\>** | | Jump forward to the definition again. |
| **K** | `buf.hover` | Displays floating documentation about the symbol. |
| **\<C-k\>** | `signature_help` | Displays signature help for functions/methods while typing parameters (Insert Mode). |
| **gr** | `buf.references` | Requests references from the attached language server(s). |
| **\<Space\> rn** | `buf.rename` | Requests a semantic rename; scope depends on the language server. |
| **\<Space\> ca** | `buf.code_action` | Shows code actions (Quick Fix, Refactor, Imports). |
| **\<Space\> f** | `buf.format` | Formats the current buffer (via LSP or `none-ls`). |
| **\<Space\> ih** | `inlay_hint` | Toggles the display of inlay hints in the current buffer. |

## **5. Generators & Autocompletion (Blink.cmp & Neogen)**

Blink.cmp is the primary completion engine; nvim-cmp is still installed for Avante. Completion is not preselected or automatically inserted while navigating. Tab also handles snippets or falls back to normal behavior.

| Keymap | Context | Description |
| :--- | :--- | :--- |
| **\<Enter\>** | Insert Mode | Confirms the selected suggestion in the Blink menu. |
| **\<Tab\>** | Insert Mode | Selects the next item in the list or advances in the Snippet. |
| **\<S-Tab\>** | Insert Mode | Selects the previous item or goes back in the Snippet. |
| **\<Space\> nf** | Normal Mode | Neogen: Automatically generates docstrings/Javadocs for the class or method under the cursor. |

## **6. File Explorer (Neo-tree)**

Management of the file and directory tree. The global mappings are configured locally; internal mappings are plugin defaults (press `?` in the tree to inspect them).

| Keymap (Global) | Description | | Key (Internal) | Description |
| :--- | :--- | :--- | :--- | :--- |
| **\<Space\> ee** | Toggles the explorer. | | **a** | Creates a new file/folder (end with `/` for folders). |
| **\<Space\> ef** | Focuses the current file in the tree. | | **d** | Deletes a file/folder. |
| **\<Space\> ec** | Explicitly closes the explorer window. | | **r** | Renames the file. |
| **\<Space\> er** | Refreshes the tree. | | **c / x / p** | Copies / Cuts / Pastes the file. |
| **\<Space\> ed** | Opens focused on the current directory. | | **\<Enter\> / l**| Opens file or expands folder. |
| **\<Space\> eo** | Opens as a floating window. | | **?** | Shows the list of shortcuts. |
| **\<Space\> eh** | Focuses the left window (where Neo-tree is).| | | |
| **\<Space\> el** | Focuses the right window (editor). | | | |

## **7. Search (Telescope)**

Advanced fuzzy search for files, text, and buffers. Internal mappings are Telescope defaults and may vary by mode or picker.

| Keymap (Global) | Description | Key (Internal) | Description |
| :--- | :--- | :--- | :--- |
| **\<Space\> ff** | Search files by name. | **\<Enter\>** | Opens the selected file. |
| **\<Space\> fg** | Search for text occurrences. | **\<C-v\>** | Opens in a vertical split. |
| **\<Space\> fb** | List open buffers. | **\<C-s\>** | Opens in a horizontal split. |
| **\<Space\> fh** | Search in Neovim Help. | **\<Esc\>** | Closes the Telescope window. |
| **\<Space\> fs** | Search methods/variables in the current class. | | |

## **8. Diagnostics & Symbols (Trouble)**

Structured visualization of code errors and symbols.

| Keymap | Action | Description |
| :--- | :--- | :--- |
| **\<Space\> xx** | `diagnostics toggle` | Toggles diagnostics currently known to Neovim, including informational entries. |
| **\<Space\> xb** | `buffer diagnostics` | Toggles diagnostics for the current buffer. |
| **\<Space\> cs** | `symbols toggle` | Toggles the symbol structure (outline). |
| **\<Space\> cl** | `lsp toggle` | Toggles LSP definitions and references. |
| **\<Space\> xl** | `loclist toggle` | Opens the Location List. |
| **\<Space\> xq** | `qflist toggle` | Toggles the Quickfix List. |
| `<Space> xe` | Error filter | Displays ERROR-level diagnostics only. |
| `<Space> xf` | `vim.diagnostic.open_float()` | Shows diagnostics on the current line. |
| `<Space> xs` | `:DiagnosticSummary` | Counts current-buffer diagnostics by source and severity. |
| `]d` / `[d` | Native | Next / previous diagnostic. |
| `:DiagnosticSummary` | Custom command | Same summary without using a mapping. |

## **9. Comments (Comment.nvim)**

The following are plugin/native default bindings rather than explicit custom global mappings; verify with `:verbose nmap gc` if behavior differs.

Tools for code productivity and quick commenting.

| Keymap / Command | Description |
| :--- | :--- |
| **gcc** | Comments/Uncomments the current line. |
| **gc{motion}** | Comments the area defined by the motion (e.g., `gcG`). |
| **gc** (Visual) | Comments the visual selection. |
| **gbc** | Block comments the current line. |
| **gb{motion}** | Block comments the area defined by the motion. |
| **gb** (Visual) | Block comments the visual selection. |
| **gco** | Inserts a commented line **below** and enters Insert Mode. |
| **gcO** | Inserts a commented line **above** and enters Insert Mode. |
| **gcA** | Inserts a comment at the end of the current line and enters Insert Mode. |

## **10. Git (Neogit)**

Git interface inside Neovim. Internal keys below are plugin defaults; use `?` for the current menu.

**Access:** Type `:Neogit<CR>` (no global shortcut defined).

**Internal Commands (Neogit Window)**

| Key | Action | Description |
| :--- | :--- | :--- |
| **s** | Stage | Adds the selected file or hunk to the index. |
| **u** | Unstage | Removes the selected file or hunk from the index. |
| **c** | Commit | Opens the window to write the commit message. |
| **P (Shift+p)** | Push | Opens the push menu. |
| **F (Shift+f)** | Pull | Opens the pull menu. |
| **?** | Help | Shows all Neogit shortcuts. |
| **q** | Close | Closes the Neogit window. |

## **11. Artificial Intelligence (Avante.nvim)**

AI-assisted coding through the configured Avante fork (OpenRouter, Gemini, Groq). These mappings were documented in the original cheat sheet and are plugin-provided, not explicitly registered by this repository; verify against the loaded fork with `:FzfLua keymaps`.

| Keymap | Context | Description |
| :--- | :--- | :--- |
| **\<Space\> aa** | Normal / Visual | Shows the Avante chat sidebar (Ask). |
| **\<Space\> ae** | Normal / Visual | Edits the selected code via AI prompt. |
| **\<Space\> ar** | Normal | Refreshes the sidebar. |
| **\<Space\> af** | Normal | Switches the AI provider/model on the fly. |
| **\<Space\> a?** | Normal | Shows all available Avante keymaps. |

> [!NOTE]
> When the Avante sidebar is focused, you can use `<Tab>` and `<S-Tab>` to navigate between sections, and `<CR>` to submit your prompt.

## **12. Background Magic (Automatic Plugins)**

Tools that operate without direct shortcuts.

- **nvim-autopairs:** Automatically closes parentheses, brackets, and quotes.
- **none-ls:** Formatting on save via Prettierd (or Prettier fallback) and StyLua; Markdown is excluded from Prettier formatting here. Use `:LspEslintFixAll` for on-demand fixes in buffers with ESLint attached.
- **nvim-treesitter:** Advanced syntax highlighting and indentation.
- **indent-blankline:** Visual indentation guides.
- **nvim-lsp-file-operations:** Updates imports in other files when renaming via Neo-tree.
- **nvim-window-picker:** When opening a file via Neo-tree with multiple splits, prompts you to type a letter over the target window.
- **lazydev.nvim:** Configures Lua LSP to understand the Neovim API, ensuring autocompletion while editing `init.lua`.

## 13. FzfLua — fuzzy navigation and search

FzfLua is already a dependency of Avante. The custom shortcuts below give it its own `z` family; Telescope retains its `f` mappings. All shortcuts are Normal mode. Search starts in the current working directory unless a picker is given another directory; use `:pwd` to check it.

| Custom key | Command | Purpose |
| --- | --- | --- |
| `<Space> zf` | `:FzfLua files` | Find files. |
| `<Space> zg` | `:FzfLua live_grep` | Search project text. |
| `<Space> zw` | `:FzfLua grep_cword` | Search word under cursor. |
| `<Space> zb` | `:FzfLua buffers` | Find open buffers. |
| `<Space> zo` | `:FzfLua oldfiles` | Find recent files. |
| `<Space> zl` | `:FzfLua blines` | Find lines in current buffer. |
| `<Space> zr` | `:FzfLua resume` | Resume previous picker. |
| `<Space> zk` | `:FzfLua keymaps` | Find keymaps. |
| `<Space> zz` | `:FzfLua builtin` | List available pickers. |
| `<Space> zh` | `:FzfLua helptags` | Find help tags. |
| `<Space> zd` | `:FzfLua diagnostics_workspace` | Find diagnostics. |
| `<Space> zs` | `:FzfLua lsp_document_symbols` | Find document symbols. |
| `<Space> zc` | `:FzfLua command_history` | Find command history. |
| `<Space> zt` | `:FzfLua git_status` | Find Git changes. |

### More pickers (no custom mapping required)

| Command | Use |
| --- | --- |
| `:FzfLua grep` | Enter a search pattern, then narrow the matches. |
| `:FzfLua live_grep_glob` | Restrict content search by filename pattern. |
| `:FzfLua lines` | Find text across loaded buffers. |
| `:FzfLua tabs` | Navigate between tab pages. |
| `:FzfLua treesitter` | Browse symbols from the current syntax tree. |
| `:FzfLua git_files` | Select tracked files. |
| `:FzfLua git_diff` | Browse changed files. |
| `:FzfLua git_commits` | Inspect repository history. |
| `:FzfLua git_bcommits` | Inspect current-file history. |
| `:FzfLua git_blame` | Inspect line authorship. |
| `:FzfLua git_branches` | Browse and switch branches. |
| `:FzfLua git_stash` | Browse stashes. |
| `:FzfLua lsp_references` | Browse usages of the symbol at the cursor. |
| `:FzfLua lsp_definitions` | Browse definition locations. |
| `:FzfLua lsp_implementations` | Browse implementation locations. |
| `:FzfLua lsp_workspace_symbols` | Find symbols through an attached LSP. |
| `:FzfLua lsp_code_actions` | Choose available code actions. |
| `:FzfLua diagnostics_document` | Browse diagnostics in the current document. |
| `:FzfLua quickfix` / `:FzfLua loclist` | Browse existing result lists. |
| `:FzfLua commands` | Discover Ex commands. |
| `:FzfLua search_history` | Browse previous search patterns. |
| `:FzfLua marks` / `:FzfLua jumps` | Navigate recorded positions. |
| `:FzfLua registers` | Inspect stored register contents. |
| `:FzfLua nvim_options` | Inspect or change editor options. |
| `:FzfLua dap_breakpoints` | Inspect DAP breakpoints. |
| `:FzfLua dap_configurations` | Choose a debug configuration. |

Git, options, commands, and keymaps pickers can perform actions rather than just display data. In particular, Enter in the Git commits picker can check out a commit; inspect the picker help before accepting a selection. LSP and DAP pickers require their respective integrations.

### Inside a file or grep picker (upstream defaults)

| Key | Action |
| --- | --- |
| `Ctrl+j` / `Ctrl+k` or arrows | Move through results (where supported). |
| `Enter` | Open one selected entry; multiple entries may go to quickfix. |
| `Ctrl+s` | Open a horizontal split. |
| `Ctrl+v` | Open a vertical split. |
| `Ctrl+t` | Open a tab page. |
| `Alt+q` | Send selection to quickfix. |
| `Alt+h` | Toggle hidden files where supported. |
| `Alt+i` | Toggle ignore rules where supported. |
| `Ctrl+g` | Switch grep/live-grep modes in supported search pickers. |
| `F1` | Show picker help. |
| `Esc` | Close the picker under the usual defaults. |

The exact actions vary by picker and terminal; use F1 to check before executing an unfamiliar action.

### Examples

```vim
:FzfLua live_grep
:FzfLua files
:lua require('fzf-lua').live_grep({ search = 'diagnostic' })
:lua require('fzf-lua').files({ cwd = vim.fn.stdpath('config') })
```

- Find a TypeScript method by name: `Space zg`, type the name, then Enter.
- Search for the identifier under the cursor: `Space zw`.
- Reopen the previous picker: `Space zr`.
- Find a mapping by its description: `Space zk`, type `Debug` or `Trouble`.
- Search within TypeScript files: run `:FzfLua live_grep_glob` and use a query such as `diagnostic -- *.ts`.
- Find all available pickers: `Space zz` (or `:FzfLua builtin`).

Requirements: `fzf`, `rg` for recommended text search, and `fd` for fast file search. Run `:checkhealth config` to inspect the executables on your current platform.

Reference: [FzfLua documentation at the locked revision eabc396](https://github.com/ibhagwan/fzf-lua/blob/eabc3960f3b6748f4d799ab7d5774538b5150f4c/README.md).

## 14. Native editing and navigation

These commands are part of Vim/Neovim, not added by this repository. Unless marked otherwise, use Normal mode. Counts can precede many motions and operators, e.g. `5j`, `3dd`, or `2w`.

| Key | Action |
| --- | --- |
| `i` / `a` / `I` / `A` | Insert before/after cursor or at start/end of line. |
| `o` / `O` | Open a new line below/above. |
| `v` / `V` / `Ctrl+v` | Character/line/block selection. |
| `h j k l` | Move left/down/up/right. |
| `w` / `b` / `e` | Move by words. |
| `0` / `^` / `$` | Start, first nonblank, end of line. |
| `gg` / `G` / `42G` | First line, last line, line 42. |
| `f{char}` / `t{char}` / `;` / `,` | Find character on line and repeat/reverse. |
| `%` | Jump to a matching delimiter. |
| `Ctrl+d` / `Ctrl+u` | Scroll half a page down/up. |
| `zz` / `zt` / `zb` | Position cursor line at center/top/bottom of window. |
| `u` / `Ctrl+r` | Undo / redo. |
| `.` | Repeat last change. |
| `dd` / `yy` / `p` / `P` | Delete line, yank line, paste after/before. |
| `ciw` / `diw` / `yiw` | Change/delete/yank current word. |
| `ci"` / `di(` / `yi{` | Operate inside paired delimiters. |
| `>>` / `<<` / `=` (Visual) | Shift indentation or reindent selection. |
| `J` | Join lines. |
| `qa` ... `q` / `@a` / `@@` | Record macro in register a, play, repeat. |
| `ma` / `'a` / `` `a `` | Set mark a, jump to line/exact position. |
| `Ctrl+o` / `Ctrl+i` | Older/newer jumplist position. |
| `za` / `zo` / `zc` / `zR` / `zM` | Toggle/open/close fold, open/close all folds. |
| `:reg` | Inspect registers. |
| `:undolist` / `:earlier 5m` / `:later 5m` | Inspect or move through undo history. |

### Search and replacement

| Key or command | Action |
| --- | --- |
| `/pattern` / `?pattern` | Forward/backward search. |
| `n` / `N` | Next/previous match relative to search direction. |
| `*` / `#` | Search word under cursor forward/backward. |
| `:%s/old/new/gc` | Replace throughout buffer, confirming each match. |
| `:s/old/new/g` | Replace on current line (or selected range). |
| `:vimgrep /pattern/j **/*.lua` | Search matching files into quickfix. |
| `:copen` / `:cnext` / `:cprevious` | Open/navigate quickfix. |
| `:lopen` / `:lnext` / `:lprevious` | Open/navigate window-local location list. |

### Files, buffers, windows, and tabs

| Key or command | Action |
| --- | --- |
| `:e path` / `:enew` | Edit file / open empty buffer. |
| `:w` / `:wa` / `:wq` / `:q` | Save, save all, save and quit, quit. |
| `:ls` / `:b N` / `:bnext` / `:bprevious` | List/switch buffers. |
| `:bd` | Delete current buffer (will protect unsaved changes by default). |
| `:split` / `:vsplit` | Split horizontally/vertically. |
| `Ctrl+w h/j/k/l` | Focus another window; works across OSes. |
| `Ctrl+w =` / `Ctrl+w o` | Equalize window sizes / close other windows. |
| `:tabnew` / `gt` / `gT` | New tab / next / previous. |
| `:pwd` / `:cd path` / `:lcd path` | Inspect/change global or window-local working directory. |
| `:terminal` / `Ctrl+\ Ctrl+n` | Start terminal / return from terminal mode to Normal mode. |

## 15. Plugin and LSP operations

| Command | Purpose |
| --- | --- |
| `:Lazy` / `:Lazy check` | Inspect plugins and available updates. |
| `:Lazy install` | Install missing plugins. |
| `:Lazy update` | Intentionally update plugins; review and commit lockfile changes. |
| `:Lazy restore` | Restore locked plugin revisions. |
| `:Lazy profile` / `:Lazy log` | Startup profiling / plugin change history. |
| `:Mason` / `:MasonUpdate` | Manage tools / refresh registries. |
| `:MasonInstall package` | Install a named Mason package. |
| `:MasonLog` | View Mason's log. |
| `:LspInfo` / `:checkhealth vim.lsp` | Inspect servers and LSP status. |
| `:lua vim.print(vim.lsp.get_clients({bufnr=0}))` | Inspect clients attached to current buffer. |
| `:lua vim.diagnostic.setqflist()` | Populate quickfix from available diagnostics. |
| `:lua vim.diagnostic.setloclist()` | Populate current window's location list from buffer diagnostics. |
| `:JdtCompile full` | Request full Java compilation (JDTLS attached). |
| `:JdtShowLogs` | Inspect Java server logs. |
| `:Neogit` / `:DiffviewOpen` / `:DiffviewClose` | Git interface / open or close diff view. |
| `:DapContinue` / `:DapToggleBreakpoint` | Start/resume debugger / toggle breakpoint. |
| `:DapTerminate` / `:DapShowLog` | Stop debugging / inspect DAP log. |
| `:TSUpdate` | Update installed Treesitter parsers; separate from plugin lockfile. |
| `:Inspect` / `:InspectTree` | Inspect highlights or Treesitter syntax tree. |
| `:TransparentEnable` / `:TransparentDisable` / `:TransparentToggle` | Change transparency. |

Manual formatting (`Space f`) uses the attached LSP clients, whereas the general save-time hook filters to none-ls. Rust has a separate opt-in hook. The prefix `Space f` also starts Telescope shortcuts, so a short delay can occur in LSP buffers. That existing overlap is not changed here.

## 16. Health checks and mapping discovery

| Command | Purpose |
| --- | --- |
| `:checkhealth config` | Custom cross-platform executable checks. |
| `:ToolchainCheck` | Compile and run temporary C, C++ and Cargo examples. View details in `:messages`. |
| `:checkhealth lazy` | Plugin manager health. |
| `:checkhealth mason` | External tools and registries. |
| `:checkhealth nvim-treesitter` | Parser requirements and capabilities. |
| `:messages` | Review recent editor messages. |
| `:verbose nmap <leader>` | List leader-based Normal mappings and origins. |
| `:verbose nmap <leader>z` | Inspect FzfLua mapping family. |
| `:verbose imap <Tab>` | Inspect Insert mode Tab mapping. |
| `:verbose autocmd LspAttach` | Inspect LSP attach callbacks. |
| `:lua vim.print(vim.fn.stdpath('config'))` | Find active config directory. |
| `:lua vim.print(require('core.platform'))` | Inspect detected platform. |
| `:lua print(type(require('core.utils').safe_require))` | Verify shared helper is available. |
| `:lua print(vim.lsp.log.get_filename())` | Find active LSP log. |
| `:help index` / `:help map` / `:help quickfix` | Native reference documentation. |
| `:help fzf-lua` / `:FzfLua builtin` | Plugin reference and discoverable pickers. |

For PowerShell, start Neovim first (`nvim`) and enter the `:` commands inside it. To run a Lua query from PowerShell instead, use:

```powershell
nvim --headless -c "lua vim.print(require('core.platform'))" -c "qa!"
nvim --headless -c "lua print(type(require('core.utils').safe_require))" -c "qa!"
```

Configuration references: `init.lua`, `lua/config/keymaps.lua`, `lua/config/autocmds.lua`, `lua/config/diagnostics.lua`, `lua/config/health.lua`, and `lazy-lock.json`. For plugin defaults, consult `:help`, picker help and the runtime mapping list rather than assuming every available mapping is documented here.

---

### **Ninja Tips (Native Hidden Powers)**

Since you are using the full ecosystem, here are native Vim commands combined with your extensions that **don't require new shortcuts** but speed up your editing:

- **Block Manipulation (Native Vim):** Vim understands your code structure by braces `{}` and parentheses `()`.
  - Place the cursor anywhere inside a method and type `vi{` (Visual Inside Braces). It selects the text inside the surrounding brace pair (not necessarily the entire method if nested).
  - Type `di{` to delete the entire content of the method, leaving the delimiters intact.
  - Type `yi{` to copy the entire content of the method.
- **Automatic Renaming (Neo-tree + LSP):** Thanks to `nvim-lsp-file-operations`, when you open Neo-tree (`<Space> ee`), focus on a Java file, and press `r` to rename it, the file-operations integration can request import updates from a compatible language server. Review the edits; it is not guaranteed for every language or rename.
- **Window Picker:** When you have 3 or more split windows and try to open a new file via Neo-tree, the picker can show letters over eligible windows. Just type the corresponding letter to open the file exactly where you want, without messing up your current layout.

## 17. Rust Development (rust-analyzer & Cargo)

Open a Rust file in a Cargo project. The native LSP mappings, Blink.cmp and Trouble work with `rust_analyzer` after it attaches. Clippy is the configured check-on-save command. Rust format on save is off by default.

| Key / Neovim command | Action |
| --- | --- |
| `gd`, `K`, `gr` | Definition, hover and references |
| `Space rn`, `Space ca` | Rename and code actions |
| `Space ih` | Toggle inlay hints |
| `Space f` | Manual LSP formatting |
| `:LspCargoReload` | Reload Cargo workspace metadata |
| `:DiagnosticSummary` | Inspect diagnostic counts by source |

Run the following commands in a shell from the Cargo project root (or use `:terminal cargo ...` when Neovim's working directory is that root):

| Shell command | Action |
| --- | --- |
| `cargo check` | Check the project without producing an executable |
| `cargo clippy --all-targets` | Run Clippy checks |
| `cargo fmt` | Format the project |
| `cargo fmt -- --check` | Check formatting without changing files |
| `cargo build` / `cargo build --release` | Build debug / release artifacts |
| `cargo run` | Build and run a binary |
| `cargo test` | Run tests |
| `cargo doc --open` | Generate and open documentation |

### Rust formatting preferences

| Normal mode or command | Action |
| --- | --- |
| `Space ra` | Toggle format on save for the nearest Cargo manifest |
| `:RustFormatOnSave status` | Show the root and current preference |
| `:RustFormatOnSave on` | Enable for this crate |
| `:RustFormatOnSave off` | Disable for this crate |

Only the current buffer is formatted before writing. The preference persists under
`stdpath("state")/rust-format-on-save` using a hash of the canonical crate directory.
If exactly one rust-analyzer formatter is available, the save hook waits up to 2.5 seconds.
Otherwise it warns and allows the write. Moving a crate can change its preference key.

### Debugging Cargo binaries

Install CodeLLDB with `:MasonInstall codelldb`. Save the Rust buffer first.
Use `Space db` to toggle a breakpoint, then `F9`, `Space dr` or `Space dc`
to build and launch a binary or continue an active debug session.
Use F10 to step over, F11 to step into, F12 to step out and `Space dq` to stop.
While Cargo is building, use `Space rs` to cancel the build.

The nearest Cargo manifest determines the working directory. The debugger uses
the executable reported by cargo build --bins and prompts for multiple binaries.
This shortcut targets native binaries. Test harnesses and examples are excluded.

Use the Cargo shortcuts below for Rust projects.

### Cargo shortcuts in Rust buffers

Save your changes first. Commands use the nearest Cargo.toml above the file.
One Cargo shortcut runs at a time per Neovim instance.

| Normal mode | Command |
| --- | --- |
| `Space rc` | cargo check |
| `Space rb` | cargo build |
| `Space rr` | cargo run in an interactive terminal |
| `Space rt` | cargo test |
| `Space rl` | cargo clippy --all-targets |
| `Space rf` | cargo fmt -- --check (read-only) |
| `Space rd` | cargo doc --open |
| `Space rs` | Request cancellation of the active Cargo shortcut |

Use Ctrl-\\ then Ctrl-N to leave terminal input mode before Space rs.
Use Ctrl-C in the terminal to interrupt an interactive program.
Background commands open Quickfix for compiler diagnostics or failure output.
Use `:cnext`, `:cprevious`, `:cclose` or `Space xq` (Trouble).
A clean run preserves the previous list. Check its title before navigating.

### Checking native toolchains

Run `:ToolchainCheck` on demand. It uses temporary files outside your project.
It tests the first available compiler per language and reports its path.
CC and CXX must each name a single executable. A Windows LLVM-MinGW x64
probe also checks DLL compilation with the explicit GNU target.
These examples use their own flags and do not build a Tree-sitter grammar.

Cargo builds and runs a dependency-free example offline with a fresh target
directory. The temporary directory uses its own Rustup context, so a project
override may select a different toolchain. The checks run sequentially and
can block the editor while they run. A failing compiler does not skip the rest.

## 18. C and C++ builds

These buffer-local actions save the current file. Save other modified files first.
Use only with trusted source trees. Check the detected root before running CMake.

| Shortcut | Command | Action |
|---|---|---|
| `Space cb` | `:CppBuild` | Build with debug symbols and print the output path. |
| `F5` or `Space cr` | `:CppRun` | Build and run in a terminal split. |
| `F9`, `Space dc` or `Space dr` | `:CppDebug` | Build and launch CodeLLDB or continue the active session. |
| `Space cx` | `:CppStop` | Cancel builds started from this buffer. |
| | `:CppInfo` / `:CppInfo!` | Inspect the source, root, build directory and drivers. |
| | `:CppBuild!`, `:CppRun!`, `:CppDebug!` | Force single-source mode. |
| | `:DapContinue` | Choose a prebuilt executable when no session is active. |

On Windows, check `:DapToggleRepl` after F9 finishes. C/C++ output captured from adapter logs appears at exit.
Use F5 for interactive input such as `scanf` or `std::cin` without debugging.

Use `Space db` to toggle a breakpoint and `Space dq` to stop debugging.
Run `:CppBuild` after changing CMake flags or include directories. Check `compilation_database` in `:CppInfo`.
CMake uses Ninja and prompts when multiple executables exist. Override the
detected project with `:let b:cpp_root = 'D:/path/to/project'`.
Build failures open Quickfix. Reopen it with `:copen`.
