# Neovim configuration

For Neovim 0.13. Plugins come from `vim.pack`; LSP, treesitter,
completion, the file browser, undotree, multicursor and the pickers are all
builtin. One plugin:

- **fff** finds files and greps. Its post-install hook in `init.lua` downloads
  or builds its binary.

`:packupdate` updates it, and the resolved commit is in `nvim-pack-lock.json`. Also assumed installed: ripgrep, universal-ctags,
a C compiler (for treesitter parsers) and the language servers in `lsp/`.

Keymaps are in [KEYMAPS.md](KEYMAPS.md).

## 0.13 features

This config uses 0.13's `vim.pack`, multicursor, UI2, native
undotree, filesystem-watcher `autoread`, structural treesitter
selection, rich command completion items, `winpinned`, and yank/put operation
highlighting. Useful builtins that need no config include:

- `:restart` / `ZR` restarts Nvim while restoring the session; `:restart!`
  starts clean.
- `al` and `il` select the whole buffer or current trimmed line in Visual or
  operator-pending mode.
- `q:`, `q/` and `q?` are now normal buffers: splits, async work and
  `inccommand` keep working inside them.
- `:log lsp`, `:uptime`, `:browse oldfiles`, and `z=` expose native log,
  runtime, old-file and spelling UIs.
- `:packadd nvim.difftool` adds `:DiffTool left right`, including directory
  comparison and rename detection.
- `vim.ui.img` displays images in supported terminals; run
  `:checkhealth vim.health` to see whether the current terminal qualifies.

## Layout

```
init.lua                plugins, module wiring, colorscheme, ui2
lua/config/
  options.lua           options, cmdline autocompletion, no bold/italic/underline
  keymaps.lua           editing, quickfix stepping, <Tab> and member completion
  lsp.lua               servers, gd (LSP else tags), clangd unity-build definition
  pickers.lua           fff, plus native oldfiles, :Grep, symbols
  treesitter.lua        highlighting, :TSInstall/:TSUpdate/:TSList
  ts_indent.lua         indents.scm engine (used by Jai)
  project.lua           project root, vendored dirs every scanner skips
  clangd_setup.lua      :ClangdSetup
  ctags.lua             :Ctags, &tags and &path for C
  c_complete.lua        struct members after . -> :: for C without an LSP
  c_indent.lua          the case-label indent fix for C
  format.lua            odinfmt, Prettier, Prettier indent options
  notes.lua dividers.lua comment_tags.lua
lua/launch/             project.4coder keys, build terminal, build errors
lua/hh/                 scope shading, project macro highlighting, picker dim
                        (set up once in init.lua, for every colorscheme)
lsp/                    one file per language server
colors/                 hhblack (default, Handmade Hero) and naysayer (Jonathan Blow)
after/ ftdetect/ queries/ syntax/
```

## Colorschemes

`hhblack` (the default) and `naysayer` are ports of the 4coder themes. Each
defines the groups the rest of the config paints with: `HHScope1..N` for scope
shading, `HHDim` for the picker backdrop, and `MCursor` for multicursors. To
choose one at startup, change the `vim.cmd.colorscheme(...)` line in
`init.lua`.

## LSP

Servers are enabled in `lua/config/lsp.lua` and configured in `lsp/`. The
builtin commands cover the rest: `:checkhealth vim.lsp`,
`:lsp restart|stop|enable [name]`, `:log lsp`.

Diagnostics are received but never drawn: `<leader>vd`, `<leader>qf` and
`<leader>qq` still show them, and `:lua vim.diagnostic.enable()` turns them on.

Jai uses Nvim's built-in `.jai` detection, the local `syntax/jai.vim` fallback,
the native Tree-sitter parser installed by `:TSInstall jai`, and Jails from
`lsp/jails.lua`. The old `jai.vim` package is unnecessary because the local
syntax is its current rule set plus function-call highlighting.

## C / C++

These are unity builds.

**clangd is opt-in.** It only attaches where `:ClangdSetup` has written a
`.clangd`: each unity TU's includes become an `-include` chain, scoped to the
directories that TU covers. It also writes a flagless
`compile_commands.json`, because clangd's background indexer only takes its
file list from one. A database a build system writes is kept. Gitignore
`.cache/clangd/` and `compile_commands.json`. Run `:ClangdSetup!` again after
adding a module directory.

**Without clangd**, `:Ctags` builds a per-project tags file under
`~/.cache/nvim/tags/`. `gd` is a tag jump, `<Tab>` completes words from the
buffers and the tags file, and typing `.`, `->` or `::` lists struct members.
Treesitter resolves the variable's type and the tags file supplies the
members.

Indent width is 2 unless the project has an `.editorconfig`.

## Formatting

Manual, with `<leader>f`. Odin goes through `odinfmt`, which picks up the
nearest `odinfmt.json` (`vim.g.odinfmt_on_save = true` formats on save). JS/TS
goes through the project's own Prettier, then eslint's fixAll. JS/TS buffers
also take `tabWidth`/`useTabs` from the project's Prettier config, overrides
included.

## Build and run (project.4coder)

Per-project commands come from the project's `project.4coder`, the same file
4coder reads, so one file serves both editors.

```
commands =
{
  .build = { .win = "build.bat", .mac = "./build.sh", .out = "*compilation*", .save_dirty_files = true, },
  .run   = { .win = "build\\game.exe", .mac = "./build/game", .out = "*run*", },
};
fkey_command = { .F1 = "build", .F2 = "run", };
```

A command runs this OS's line (`.win`, `.linux` or `.mac`) in the folder that
holds `project.4coder`. `fkey_command` keys are bound while a file under that
folder is current; a command with no line for this OS gets no key.
`<leader>ft` picks any command, named ones included. `save_dirty_files`
saves your files first. Saving `project.4coder` rebinds the keys.

Commands run in a terminal in a bottom pane that does not take focus: colours
stay, and `i` in the pane types into the program (lldb, a game reading
input), `<Esc>` stops typing. `out` names the terminal (default
`*compilation*`); starting a command replaces whatever ran under that name.
The pane closes by itself when a command exits 0 with nothing in quickfix.
`q` closes the pane and the job keeps running, `<leader>o` brings it back,
`<C-c>` in the pane or `<leader>x` stops it, and `g` in the pane or
`<leader>r` anywhere runs it again.

When a command exits, its errors become the quickfix list and are marked in
the files. `<M-n>` / `<M-p>` step through them, from the pane too, stopping
once per error: clang `note:` lines, Jai `Info:` and `...` lines and a second
message for the same line are left out. `<CR>` on any output line, those
included, jumps to it. Errors are read from the program's raw output, so
the pane wrapping a long line does not lose them. One errorformat covers Jai,
clang, gcc, zig, MSVC, Odin, Rust, CMake and ESLint.

`<leader>b` runs `:Make`, the build command detected from the project's files
(`lua/launch/make.lua`). For Jai it builds `build.jai`, then `first.jai`,
falling back to the current file.
