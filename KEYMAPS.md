# Keymaps

Leader is `<Space>`. Built-in Neovim defaults are listed where the config relies on them.

## Editing (config/keymaps.lua)

| Key | Mode | Action |
|---|---|---|
| `<leader>pv` | n | Directory browser at the current file's dir |
| `J` / `K` | v | Move lines down/up |
| `J` | n | Join lines, cursor stays |
| `<C-d>` / `<C-u>` | n | Half page down/up, centered |
| `n` / `N` | n | Next/prev match, centered |
| `<Esc>` | n | Clear search highlight |
| `<leader>p` | x | Paste without yanking |
| `<leader>d` | n,v | Delete without yanking |
| `<leader>s` | n | Substitute the word under the cursor |
| `<leader>f` | n | Format: odinfmt for Odin, Prettier then eslint fixAll for JS/TS |
| `<leader>u` | n | Undotree (builtin `nvim.undotree`) |
| `<leader>ih` | n | Toggle inlay hints |
| `<leader>vs` / `<leader>vS` | n,v / v | Select parent / child treesitter node |
| `<leader><leader>` | n | Source the current file |
| `]c` / `[c` | n | Next/prev comment line |
| `<C-,>` | n | Cycle splits |
| `<C-.>` | n | Alternate buffer |
| `<leader>t` / `<leader><Tab>` / `<leader>tc` | n | New / next / close tab |

## Completion

`<Tab>` completes inline, with no popup: the first match goes into the text
and `<Tab>` again cycles. Typing `.`, `->` or `::` opens a member menu by
itself, from the LSP, or in C without one from the tags file.

| Key | Mode | Action |
|---|---|---|
| `<Tab>` | i | Complete inline: LSP when attached, else words from the buffers and tags |
| `<Tab>` / `<S-Tab>` | i | Next/prev match, inline or in the member menu |
| `<CR>` | i | Accept the selected item, else newline |
| `<C-]>` | i | Tag completion |
| `<C-s>` | i | Show signature help on demand |

`:ToggleAutoSignature` toggles automatic signature help on `(` and `,` in the
current buffer. It defaults to off in Jai and on in other filetypes.

## Multicursor (builtin, `:h multicursor`)

Follow-mode replays motions and Visual sequences at every cursor. `Q` toggles
one cursor; `zq{motion}` places cursors throughout a range.

| Key | Mode | Action |
|---|---|---|
| `<leader>Q` | n | Cursor on every search match, follow-mode on |
| `Q` | n | Toggle a cursor here |
| `zq{motion}` | n | Cursor at every match in the motion |
| `Q` | v | Cursor on each selected line, follow-mode on |
| `q=` | n | Toggle follow-mode |
| `<C-l>` / `gQ` | n | Clear / restore cursors |
| `]C` / `[C` | n | Next/prev cursor |

## Finding things (config/pickers.lua)

fff handles files and grep. The rest are native: a command whose fuzzy
completion pops up as you type (cmdline autocompletion), or a quickfix or
location list.

| Key | Mode | Action |
|---|---|---|
| `<leader>ff` | n | Find files in the repo (fff) |
| `<leader>/` | n | Grep the repo (fff; `*.c`, `src/**` and `!dir/` filters work in the query) |
| `<leader>pws` | n,v | Grep the word under the cursor / the selection (fff) |
| `<leader>fr` | n | Resume the last fff picker |
| `<leader>jg` / `<leader>js` | n | Grep Jai modules / by symbol kind (fff) |
| `<leader>fb` | n | Buffers, most recent first (`:b`) |
| `<leader>fo` | n | Browse old files (`:browse oldfiles`) |
| `<leader>pg` | n | Grep including gitignored files into quickfix (`:Grep`) |
| `<leader>ds` | n | Document symbols to the location list (LSP, else ctags on the file) |
| `<leader>ws` | n | Workspace symbols (LSP into quickfix, else `:tag` completion) |
| `<leader>ss` | n | Section comments to the location list |
| `]s` / `[s` | n | Next/prev section comment |

Inside fff: `<C-j>`/`<C-k>` move, `<S-Tab>` cycles plain/regex/fuzzy grep, `<C-q>` sends to quickfix.
In a cmdline popup: `<Tab>` picks, `<Up>`/`<Down>` walk history.

## Quickfix and location list

| Key | Mode | Action |
|---|---|---|
| `<C-k>` / `<C-j>` | n | Next/prev quickfix item; the first press on a new list lands on item 1 |
| `<M-n>` / `<M-p>` | n | Same, Emacs-style next/previous error (`<M-N>` also goes back) |
| `<leader>k` / `<leader>j` | n | Next/prev location list item |
| `<leader>qo` / `<leader>qc` | n | Open/close quickfix |
| `<leader>qf` / `<leader>qq` | n | Diagnostics to quickfix / location list |
| `<leader>vd` | n | Diagnostics for the line in a float |
| `]q` `[q` `]Q` `[Q` | n | Builtin quickfix stepping |

## LSP (config/lsp.lua)

| Key | Mode | Action |
|---|---|---|
| `gd` | n | Definition from the LSP (asks the index by name when clangd answers with the call site), else a tag jump |
| `gv` | n | Definition in the other split |
| `gD` | n | Declaration |
| `<leader>vi` | n | Incoming calls |
| `K` | n | Hover (builtin) |
| `grn` `grr` `gra` `gri` `grt` `gO` | n | Rename, references, code action, implementation, type definition, document symbols (builtin) |

## Build and run (launch/)

| Key | Mode | Action |
|---|---|---|
| *project.4coder F-keys* | n | Run that command in the output terminal |
| `<leader>b` | n | `:Make` with the detected build command |
| `<leader>r` | n | Repeat the last build or launch command |
| `<leader>o` | n | Toggle the output pane (the job keeps running) |
| `<leader>x` | n | Stop running jobs |
| `<leader>ft` | n | Pick a project.4coder command |
| `<CR>` / `g` / `q` / `<C-c>` | n | In output: jump to error / rerun / close / stop the job |
| `i` / `<Esc>` | n / t | In output: type into the program / stop typing |

## Notes (config/notes.lua)

| Key | Mode | Action |
|---|---|---|
| `<leader>n` | n | Open ~/notes |
| `<leader>nn` | n | New note |
| `<leader>nf` / `<leader>ns` | n | Find notes by name / search their contents (fff) |
| `<leader>ng` | n | Notes git status |

## Directory browser (after/ftplugin/directory.lua)

| Key | Mode | Action |
|---|---|---|
| `<CR>` / `-` / `R` | n | Open, up, reload (builtin) |
| `%` | n | New file here (`:w` creates it) |
| `d` | n | New directory |
| `D` | n | Delete the entry (confirms) |
| `r` | n | Rename the entry |

## Treesitter

| Key | Mode | Action |
|---|---|---|
| `<leader>ts` | n | Show the buffer's parser |
| `<leader>hi` | n,v | `:Inspect` under the cursor / across the selection |
| `<leader>vs` / `<leader>vS` | n,v / v | Start/grow / shrink structural selection |
| `]N` / `[N` | v | Extend structural selection across next / previous sibling nodes |
