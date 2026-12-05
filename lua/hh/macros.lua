-- 4coder-style project #define highlighting plus the yg_*/type keyword rules,
-- for C-family buffers in every colorscheme. A decoration provider splits each
-- drawn line into identifiers once and looks every one up in a table, so the
-- cost does not grow with the number of macros.
local M = {}

local C_FT = { c = true, cpp = true, objc = true, objcpp = true, metal = true }
local SOURCE_GLOBS = { '*.h', '*.c', '*.hpp', '*.cpp', '*.cc', '*.hh', '*.m', '*.mm', '*.metal' }
local SKIP_DIRS = require('config.project').SKIP_DIRS
local ROOT_MARKERS = { '.git', 'compile_commands.json', '.clangd' }

local ns = vim.api.nvim_create_namespace('hh_macros')
-- Above treesitter's 100.
local PRIORITY = 150

-- Storage-class words. A declaration they start reads `STORAGE Type name(`.
local STORAGE = {}
for _, w in ipairs({
  'internal', 'function', 'global', 'local_persist', 'thread_local', 'inline', 'static',
  'force_inline', 'no_inline', 'read_only', 'write_only', 'shared', 'exported',
}) do
  STORAGE[w] = true
end

-- The prefix macros whose next word is the return type.
local RETURN_PREFIX = { yg_internal = true, yg_inline = true, arc_internal = true, arc_inline = true }

local WORDS = {}
for _, w in ipairs({
  'yg_internal', 'yg_inline', 'yg_global', 'yg_local_persist',
  'arc_internal', 'arc_inline', 'arc_global', 'arc_local_persist',
  'thread_local', 'force_inline', 'no_inline', 'read_only', 'write_only', 'shared', 'exported',
}) do
  WORDS[w] = 'YgKeyword'
end
local function add_types(group, prefixes, suffixes)
  for _, p in ipairs(prefixes) do
    for _, s in ipairs(suffixes) do WORDS[p .. s] = group end
  end
end
add_types('YgType', { 'u', 's', 'b', 'i' }, { '8', '16', '32', '64' })
add_types('YgType', { 'f32', 'f64', 'void', 'usize', 'isize', 'uptr', 'iptr' }, { '' })
add_types('YgUserType', { 'Arena', 'Scratch', 'String8', 'R_Handle', 'Direction8' }, { '' })
add_types('YgUserType', { 'Vec2', 'Vec3', 'Vec4' }, { '', 'F32', 'F64', 'S16', 'S32', 'S64' })
add_types('YgUserType', { 'Mat3', 'Mat4', 'Quaternion' }, { '', 'F32' })
add_types('YgUserType', { 'Rng1', 'Rng2' }, { '', 'F32', 'U32', 'U64', 'S16', 'S32' })
add_types('YgUserType', { 'Entity' }, { '', 'Handle', 'Store', 'Pool', 'Kind', 'Flags' })

-- [root] = { NAME = true } once its scan landed.
local macros_by_root = {}
-- [root] = true while a scan is in flight.
local scanning = {}
-- [buf] = root, or false for a buffer outside any project.
local root_of = {}
local NO_MACROS = {}

local function parse_defines(out)
  local names = {}
  for line in out:gmatch('[^\r\n]+') do
    local name = line:match('#%s*define%s+([A-Za-z_][A-Za-z0-9_]*)')
    if name then names[name] = true end
  end
  return names
end

local function scan_cmd(dir)
  if vim.fn.executable('rg') == 1 then
    local cmd = { 'rg', '--no-heading', '--no-line-number', '-N', '-I',
      '-e', '^\\s*#\\s*define\\s+[A-Za-z_][A-Za-z0-9_]*' }
    for _, g in ipairs(SOURCE_GLOBS) do
      vim.list_extend(cmd, { '-g', g })
    end
    -- rg is last-match-wins, so the excludes come after the includes.
    for _, d in ipairs(SKIP_DIRS) do
      vim.list_extend(cmd, { '-g', '!**/' .. d .. '/**' })
    end
    cmd[#cmd + 1] = dir
    return cmd
  end
  local cmd = { 'grep', '-rhE',
    '^[[:space:]]*#[[:space:]]*define[[:space:]]+[A-Za-z_][A-Za-z0-9_]*' }
  for _, g in ipairs(SOURCE_GLOBS) do
    cmd[#cmd + 1] = '--include=' .. g
  end
  for _, d in ipairs(SKIP_DIRS) do
    cmd[#cmd + 1] = '--exclude-dir=' .. d
  end
  cmd[#cmd + 1] = dir
  return cmd
end

local function scan(root)
  if macros_by_root[root] or scanning[root] then return end
  scanning[root] = true
  -- rg exits 1 when it finds nothing, which is a valid empty result.
  vim.system(scan_cmd(root), { text = true }, vim.schedule_wrap(function(res)
    scanning[root] = nil
    macros_by_root[root] = parse_defines(res.stdout or '')
    vim.cmd('redraw!')
  end))
end

local function attach(buf)
  local root = vim.fs.root(buf, ROOT_MARKERS)
  root_of[buf] = root or false
  if root then scan(root) end
end

local function mark(buf, row, s, e, group)
  vim.api.nvim_buf_set_extmark(buf, ns, row, s - 1, {
    end_col = e - 1, hl_group = group, ephemeral = true, priority = PRIORITY,
  })
end

-- `gap` is the text between two words of a declaration.
local function spaces(gap) return gap:match('^%s+$') ~= nil end
local function spaces_or_stars(gap) return gap:match('^%s*%**%s*$') ~= nil end

local function paint_line(buf, row)
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
  if not line or line == '' then return end
  local macros = macros_by_root[root_of[buf]] or NO_MACROS

  local toks = {}
  for s, word, e in line:gmatch('%f[%w_]()([%a_][%w_]*)()') do
    toks[#toks + 1] = { s = s, e = e, word = word }
  end

  local group = {}
  for i, t in ipairs(toks) do
    group[i] = (macros[t.word] and 'YgKeyword') or WORDS[t.word]
  end

  -- Declaration rules only color words the table left alone, and only look
  -- ahead, so group[i] is final when token i is reached.
  for i, t in ipairs(toks) do
    local ty, name = toks[i + 1], toks[i + 2]
    local prefix = STORAGE[t.word] or t.word:match('^yg_') or t.word:match('^arc_')
    if prefix and ty and spaces(line:sub(t.e, ty.s - 1)) then
      if RETURN_PREFIX[t.word] then group[i + 1] = group[i + 1] or 'YgUserType' end
      if name and spaces_or_stars(line:sub(ty.e, name.s - 1)) then
        if STORAGE[t.word] and ty.word:match('^[A-Z]') then group[i + 1] = group[i + 1] or 'YgUserType' end
        if line:sub(name.e):match('^%s*%(') then group[i + 2] = group[i + 2] or 'Function' end
      end
    end
    if group[i] then mark(buf, row, t.s, t.e, group[i]) end
  end
end

local function set_default_links()
  vim.api.nvim_set_hl(0, 'YgKeyword', { link = 'Macro', default = true })
  vim.api.nvim_set_hl(0, 'YgType', { link = 'Type', default = true })
  vim.api.nvim_set_hl(0, 'YgUserType', { link = 'YgType', default = true })
end

function M.setup()
  set_default_links()
  local group = vim.api.nvim_create_augroup('HHMacroKeywords', { clear = true })
  vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = set_default_links })
  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    callback = function(ev)
      if C_FT[ev.match] then
        attach(ev.buf)
      else
        root_of[ev.buf] = nil
      end
    end,
  })
  vim.api.nvim_create_autocmd('BufWipeout', {
    group = group,
    callback = function(ev) root_of[ev.buf] = nil end,
  })

  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, _, buf)
      return root_of[buf] ~= nil
    end,
    on_line = function(_, _, buf, row)
      paint_line(buf, row)
    end,
  })

  vim.api.nvim_create_user_command('HHMacroDump', function()
    local root = root_of[vim.api.nvim_get_current_buf()]
    if not root then
      vim.notify('HH: no project root (need .git, compile_commands.json, or .clangd)', vim.log.levels.WARN)
      return
    end
    local names = vim.tbl_keys(macros_by_root[root] or {})
    table.sort(names)
    vim.notify(('HH: root = %s\nHH: %d #define names\nHH: first 20 = %s')
      :format(root, #names, table.concat(vim.list_slice(names, 1, 20), ', ')))
  end, { desc = 'Show the #define names the macro indexer found' })

  vim.api.nvim_create_user_command('HHMacroRescan', function()
    macros_by_root = {}
    for _, root in pairs(root_of) do
      if root then scan(root) end
    end
    vim.notify('HH: rescanning project macros')
  end, { desc = 'Re-scan the project for #define names' })
end

return M
