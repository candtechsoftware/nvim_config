-- Per-project commands from the project.4coder that 4coder reads:
--
--   commands = {
--     .build = { .win = "build.bat", .mac = "./build.sh", .out = "*compilation*", .save_dirty_files = true, },
--   };
--   fkey_command = { .F1 = "build", };
--
-- A command runs this OS's line (.win, .linux or .mac) in the directory that
-- holds project.4coder. fkey_command keys are bound while a file under that
-- directory is current, and <leader>ft picks any command. :Make and <leader>b
-- run the build command detected from the project's files.
local M = {}

local run = require('launch.run')
local project = require('config.project')
local detect_build = require('launch.make').detect

local DEFAULT_OUT = '*compilation*'

local sysname = vim.uv.os_uname().sysname:lower()
local OS = sysname == 'darwin' and 'mac' or sysname == 'linux' and 'linux' or 'win'

-- The directory holding the current project.4coder, false without one.
local current_root = nil
-- Its commands, sorted by name, each { name, cmd, out, save }.
local commands = {}
-- Its fkey_command keys, each { key, command, prev }. prev is the mapping the
-- key shadowed, restored when the project changes.
local bindings = {}
-- BufEnter fires on every buffer switch, so roots are cached per directory.
local root_by_dir = {}

-- project.4coder is C-like: `name = value;` statements whose values are
-- strings, identifiers, numbers and { .field = value, value, } compounds.
-- Strings come back as Lua strings, identifiers (true, paths) as their text.
local function parse_4coder(text)
  local tokens = {}
  local pos = 1
  while pos <= #text do
    local c = text:sub(pos, pos)
    if c:match('%s') then
      pos = pos + 1
    elseif text:sub(pos, pos + 1) == '//' then
      pos = (text:find('\n', pos, true) or #text) + 1
    elseif text:sub(pos, pos + 1) == '/*' then
      pos = (select(2, text:find('*/', pos + 2, true)) or #text) + 1
    elseif c == '"' then
      local stop = pos + 1
      while stop <= #text and text:sub(stop, stop) ~= '"' do
        stop = stop + (text:sub(stop, stop) == '\\' and 2 or 1)
      end
      -- A table, so a string such as "{" is never read as punctuation.
      tokens[#tokens + 1] = { (text:sub(pos + 1, stop - 1):gsub('\\(.)', '%1')) }
      pos = stop + 1
    else
      local word = text:match('^[%w_]+', pos) or c
      tokens[#tokens + 1] = word
      pos = pos + #word
    end
  end

  local i = 1
  local function value()
    local token = tokens[i]
    i = i + 1
    if token ~= '{' then
      return type(token) == 'table' and token[1] or token
    end
    local compound = {}
    while tokens[i] and tokens[i] ~= '}' do
      if tokens[i] == '.' then
        local field = tokens[i + 1]
        i = i + 3
        compound[field] = value()
      else
        compound[#compound + 1] = value()
      end
      if tokens[i] == ',' then i = i + 1 end
    end
    i = i + 1
    return compound
  end

  local config = {}
  while tokens[i] do
    if tokens[i + 1] == '=' then
      local name = tokens[i]
      i = i + 2
      config[name] = value()
    else
      i = i + 1
    end
  end
  return config
end

local function load_project(root)
  if not root then return {}, {} end
  local path = root .. '/project.4coder'
  local ok, config = pcall(parse_4coder, table.concat(vim.fn.readfile(path), '\n'))
  if not ok then
    vim.notify(('project.4coder: %s\n%s'):format(path, config), vim.log.levels.WARN)
    return {}, {}
  end

  local by_name, loaded = {}, {}
  for name, c in pairs(type(config.commands) == 'table' and config.commands or {}) do
    if type(c) == 'table' and type(c[OS]) == 'string' and c[OS] ~= '' then
      by_name[name] = {
        name = name,
        cmd = c[OS],
        out = type(c.out) == 'string' and c.out or DEFAULT_OUT,
        save = c.save_dirty_files == 'true',
      }
      loaded[#loaded + 1] = by_name[name]
    end
  end
  table.sort(loaded, function(a, b) return a.name < b.name end)

  local keys = {}
  for key, name in pairs(type(config.fkey_command) == 'table' and config.fkey_command or {}) do
    if by_name[name] then keys[#keys + 1] = { key = '<' .. key .. '>', command = by_name[name] } end
  end
  return loaded, keys
end

-- Terminals, quickfix and help keep the current project, so a key pressed in
-- the output pane runs the same project's command.
local function buffer_root()
  if vim.bo.buftype ~= '' then return current_root end
  local name = vim.api.nvim_buf_get_name(0)
  local dir = name ~= '' and vim.fs.dirname(name) or vim.fs.normalize(vim.uv.cwd() or '')
  if root_by_dir[dir] == nil then
    root_by_dir[dir] = vim.fs.root(dir .. '/', 'project.4coder') or false
  end
  return root_by_dir[dir]
end

local function apply_project(root)
  if root == current_root then return end

  for _, binding in ipairs(bindings) do
    pcall(vim.keymap.del, 'n', binding.key)
    if binding.prev then pcall(vim.fn.mapset, binding.prev) end
  end

  current_root = root
  commands, bindings = load_project(root)

  -- Keep the shadowed mapping (<F1> help, ...) so it comes back.
  for _, binding in ipairs(bindings) do
    local prev = vim.fn.maparg(binding.key, 'n', false, true)
    binding.prev = not vim.tbl_isempty(prev) and prev or nil
    vim.keymap.set('n', binding.key, function() run.start(binding.command, root) end,
      { silent = true, desc = 'project.4coder: ' .. binding.command.name })
  end
end

local function reload()
  root_by_dir = {}
  current_root = nil
  apply_project(buffer_root())
end

local function pick()
  if #commands == 0 then
    vim.notify('launch: no project.4coder commands here', vim.log.levels.WARN)
    return
  end
  vim.ui.select(commands, {
    prompt = 'project.4coder',
    format_item = function(c) return ('%-20s %s'):format(c.name, c.cmd) end,
  }, function(c)
    if c then run.start(c, current_root) end
  end)
end

local function stop_all()
  local n = run.stop_all()
  vim.notify(n > 0 and ('launch: stopped %d job(s)'):format(n) or 'launch: nothing running')
end

local function make(o)
  local root = project.root()
  local cmd = detect_build(root, vim.bo.filetype)
  if o.args ~= '' then cmd = cmd .. ' ' .. o.args end
  -- The command runs in the root, so `%` expands to an absolute path.
  cmd = cmd:gsub('%%', function() return vim.fn.shellescape(vim.fn.expand('%:p')) end)
  run.start({ name = ':Make', cmd = cmd, out = DEFAULT_OUT }, root)
end

function M.setup()
  run.setup()

  vim.api.nvim_create_user_command('Make', make, { nargs = '*', desc = 'Build with the detected build command' })
  vim.keymap.set('n', '<leader>b', '<cmd>Make<cr>', { desc = 'Build with the detected build command' })

  apply_project(buffer_root())

  local group = vim.api.nvim_create_augroup('launch_auto', { clear = true })
  vim.api.nvim_create_autocmd('BufEnter', {
    group = group,
    callback = function() apply_project(buffer_root()) end,
  })
  vim.api.nvim_create_autocmd('BufWritePost', { group = group, pattern = 'project.4coder', callback = reload })
  vim.api.nvim_create_autocmd('DirChanged', { group = group, callback = reload })

  vim.keymap.set('n', '<leader>o', run.toggle_pane, { desc = 'Toggle the build output pane' })
  vim.keymap.set('n', '<leader>r', run.repeat_last, { desc = 'Run the last command again' })
  vim.keymap.set('n', '<leader>x', stop_all, { desc = 'Stop running commands' })
  vim.keymap.set('n', '<leader>ft', pick, { desc = 'Pick a project.4coder command' })
end

return M
