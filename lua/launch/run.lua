-- Terminals and jobs for lua/launch. Each command runs in a terminal buffer
-- shown in one bottom pane, one job per `out` name (*compilation*, *run*,
-- ...): starting a command replaces whatever ran under that name. A terminal
-- keeps the program's colours and takes typing, so debuggers work. When a job
-- exits, the error locations in its output become the quickfix list. They are
-- read from the raw output, which the terminal's display wrapping never splits.
local M = {}

local HEIGHT = 15

-- One errorformat for every compiler, 4coder style.
local ERRORFORMAT = table.concat({
  '%Dlaunch-root: %f', -- prepended by errors() so relative paths resolve against the root
  '%f:%l\\,%c: %m', -- Jai
  '%f:%l:%c: %m', -- clang, gcc, zig
  '%f:%l: %m', -- gcc/ld, Jai without a column
  '%f(%l\\,%c): %m', -- MSVC /diagnostics:column, tsc
  '%f(%l): %m', -- MSVC
  '%f(%l) : %m', -- older MSVC
  '%f(%l:%c) %m', -- Odin
  '%.%#--> %f:%l:%c', -- Rust
  'CMake Error at %f:%l %m',
  '%f:%l:%c - %m', -- ESLint
  '%-G%.%#',
}, ',')

-- out name -> { command, root, buf, job, lines, partial }.
-- command is { name, cmd, out, save }; lines are the output lines that may
-- hold an error location.
local outs = {}

local pane_win = nil
local last_out = nil

-- The quickfix list launch owns, by id. 0 until a command first reports errors.
local qf_id = 0
local marks_ns = vim.api.nvim_create_namespace('launch_errors')

-- Only locations whose file exists count: a log line like `12:34:56: started`
-- would otherwise parse as file `12`.
local function errors(root, lines)
  local candidates = vim.list_extend({ 'launch-root: ' .. root }, lines)
  local items = vim.fn.getqflist({ lines = candidates, efm = ERRORFORMAT }).items
  return vim.tbl_filter(function(item)
    return item.valid == 1 and vim.uv.fs_stat(vim.api.nvim_buf_get_name(item.bufnr)) ~= nil
  end, items)
end

-- Id 0 would mean the current list, which may not be ours.
local function launch_items()
  if qf_id == 0 then return {} end
  return vim.fn.getqflist({ id = qf_id, items = 0 }).items
end

-- Error lines get a red tint and the message at the end of the line, warnings
-- only the message.
local function mark_errors(buf, items)
  vim.api.nvim_buf_clear_namespace(buf, marks_ns, 0, -1)
  local line_count = vim.api.nvim_buf_line_count(buf)
  for _, item in ipairs(items) do
    if item.bufnr == buf and item.lnum <= line_count then
      local warning = item.text:lower():match('^warning') ~= nil
      vim.api.nvim_buf_set_extmark(buf, marks_ns, item.lnum - 1, 0, {
        line_hl_group = not warning and 'LaunchErrorLine' or nil,
        virt_text = { { '  ' .. item.text, warning and 'DiagnosticWarn' or 'ErrorMsg' } },
        virt_text_pos = 'eol',
      })
    end
  end
end

-- New errors become the current list. A clean run empties the launch list in
-- place and leaves whatever list you are on alone.
local function to_quickfix(o)
  -- One stop per error for <M-n>. The lines a compiler adds after an error
  -- (clang `note:`, Jai `Info:` and `...`, another message for the same line)
  -- stay out; <CR> on them in the output still jumps.
  local items = {}
  for _, item in ipairs(errors(o.root, o.lines)) do
    local prev = items[#items]
    local text = item.text:lower()
    local follow_up = text:find('^note') or text:find('^info') or text:find('^%.%.%.')
      or (prev ~= nil and prev.bufnr == item.bufnr and prev.lnum == item.lnum)
    if not follow_up then items[#items + 1] = item end
  end
  local what = { items = items, title = 'launch: ' .. o.command.name }
  if #items > 0 and (qf_id == 0 or vim.fn.getqflist({ id = 0 }).id ~= qf_id) then
    vim.fn.setqflist({}, ' ', what)
    qf_id = vim.fn.getqflist({ id = 0 }).id
  elseif qf_id ~= 0 then
    what.id = qf_id
    vim.fn.setqflist({}, 'r', what)
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then mark_errors(buf, items) end
  end
  return #items
end

-- A PTY line as plain text: no colour codes, no CR, and only the final frame
-- of a `\r` progress redraw.
local function clean(line)
  line = line:gsub('\27%[[0-9;?]*[ -/]*[@-~]', ''):gsub('\r$', '')
  return (line:match('[^\r]*$'))
end

-- Keep the finished lines that may be error locations. A game logging every
-- frame would otherwise grow this without end.
local function collect(o, data)
  data[1] = o.partial .. data[1]
  o.partial = table.remove(data)
  for _, line in ipairs(data) do
    line = clean(line)
    if line:find('[:(]%d') then o.lines[#o.lines + 1] = line end
  end
end

local function pane_valid()
  return pane_win ~= nil and vim.api.nvim_win_is_valid(pane_win)
end

-- Show `buf` in the shared bottom pane, at its end so it follows the output,
-- without taking focus.
local function show(buf)
  if pane_valid() then
    vim.wo[pane_win].winfixbuf = false
    vim.api.nvim_win_set_buf(pane_win, buf)
  else
    pane_win = vim.api.nvim_open_win(buf, false, { split = 'below', win = -1, height = HEIGHT })
    local wo = vim.wo[pane_win]
    wo.winfixheight = true
    -- :only keeps the build visible; <leader>o and q still target it directly.
    wo.winpinned = true
    wo.number = false
    wo.relativenumber = false
    wo.signcolumn = 'no'
    wo.spell = false
    wo.list = false
  end
  -- Pinned to its terminal, so <M-n> from the pane opens the file in another
  -- window. The swap above has to lift it first.
  vim.wo[pane_win].winfixbuf = true
  vim.api.nvim_win_set_cursor(pane_win, { vim.api.nvim_buf_line_count(buf), 0 })
end

-- Open the error on the cursor line in the previous window, and make it the
-- launch list's current entry so <M-n> continues from there.
local function jump(out)
  local item = errors(outs[out].root, { vim.api.nvim_get_current_line() })[1]
  if item then
    for i, entry in ipairs(launch_items()) do
      if entry.bufnr == item.bufnr and entry.lnum == item.lnum and entry.col == item.col then
        vim.fn.setqflist({}, 'a', { id = qf_id, idx = i })
        break
      end
    end
    vim.cmd.wincmd('p')
    vim.cmd("normal! m'")
    vim.bo[item.bufnr].buflisted = true
    vim.api.nvim_set_current_buf(item.bufnr)
    vim.fn.cursor(item.lnum, math.max(item.col, 1))
    vim.cmd('normal! zz')
  end
end

-- Keys in the terminal. In terminal mode (i) every key but <Esc> goes to the
-- program.
local function set_keys(buf, out)
  vim.keymap.set('t', '<Esc>', [[<C-\><C-n>]],
    { buf = buf, desc = 'launch: stop typing into the program' })
  vim.keymap.set('n', '<CR>', function() jump(out) end,
    { buf = buf, desc = 'launch: jump to the error on this line' })
  vim.keymap.set('n', 'q', '<cmd>close<CR>',
    { buf = buf, desc = 'launch: close the window, the job keeps running' })
  vim.keymap.set('n', '<C-c>', function() M.stop(out) end,
    { buf = buf, desc = 'launch: stop this job' })
  -- Emacs compilation-mode uses `g` to run the command behind the output
  -- buffer again. Keep this local so ordinary buffers retain Vim's `g`
  -- prefix.
  vim.keymap.set('n', 'g', function() M.restart(out) end,
    { buf = buf, desc = 'launch: run this command again' })
end

function M.start(command, root)
  M.stop(command.out)
  if command.save then vim.cmd('silent! wall') end

  local o = outs[command.out] or {}
  outs[command.out] = o
  local old = o.buf
  -- Scratch until it becomes a terminal: swapping it into the pane fires
  -- BufEnter, and a buffer with a buftype keeps the current project's keys.
  local buf = vim.api.nvim_create_buf(true, true)
  o.command, o.root, o.buf, o.lines, o.partial = command, root, buf, {}, ''
  last_out = command.out
  set_keys(buf, command.out)
  -- Deleting the terminal kills its job, whose exit is then not reported.
  vim.api.nvim_create_autocmd('BufUnload', {
    buf = buf,
    once = true,
    callback = function()
      if o.buf == buf then o.job = nil end
    end,
  })
  show(buf)
  if old and vim.api.nvim_buf_is_valid(old) then vim.api.nvim_buf_delete(old, { force = true }) end

  -- In the pane, so the terminal takes the pane's size. Callbacks from a job
  -- this name no longer runs are dropped.
  local job = vim.api.nvim_win_call(pane_win, function()
    return vim.fn.jobstart(command.cmd, {
      term = true,
      cwd = root,
      on_stdout = function(id, data)
        if id == o.job then collect(o, data) end
      end,
      on_exit = function(id, code)
        if id ~= o.job then return end
        o.job = nil
        -- Output need not end in a newline; its last line counts too.
        collect(o, { '', '' })
        local count = to_quickfix(o)
        vim.notify(('launch: %s exited %d, %d error(s)'):format(command.name, code, count),
          code == 0 and vim.log.levels.INFO or vim.log.levels.WARN)
        -- A clean finish has nothing to look at; <leader>o shows it again.
        if code == 0 and count == 0 and pane_valid() and vim.api.nvim_win_get_buf(pane_win) == o.buf then
          vim.api.nvim_win_close(pane_win, false)
        end
      end,
    })
  end)
  if job <= 0 then
    vim.notify('launch: could not start ' .. command.cmd, vim.log.levels.ERROR)
  else
    o.job = job
  end
end

-- Run an output's command again. The command and root live on the output, so
-- this also works after changing buffers or directories.
function M.restart(out)
  local o = outs[out]
  if not o then
    vim.notify('launch: no command to run again for ' .. out, vim.log.levels.WARN)
    return false
  end
  M.start(o.command, o.root)
  return true
end

function M.repeat_last()
  if not last_out then
    vim.notify('launch: no previous command', vim.log.levels.WARN)
    return false
  end
  return M.restart(last_out)
end

function M.stop(out)
  local o = outs[out]
  local running = o ~= nil and o.job ~= nil
  if running then
    -- Hanging up the PTY reaches the whole process group, so a `build && app`
    -- chain dies with its shell.
    vim.fn.jobstop(o.job)
    o.job = nil
  end
  return running
end

function M.stop_all()
  local n = 0
  for out in pairs(outs) do
    if M.stop(out) then n = n + 1 end
  end
  return n
end

-- Hiding the pane never stops the job.
function M.toggle_pane()
  local o = outs[last_out]
  if pane_valid() then
    vim.api.nvim_win_close(pane_win, false)
  elseif o and vim.api.nvim_buf_is_valid(o.buf) then
    show(o.buf)
  else
    vim.notify('launch: no output to show', vim.log.levels.WARN)
  end
end

local function set_highlights()
  vim.api.nvim_set_hl(0, 'LaunchErrorLine', { bg = '#3d2a30' })
end

function M.setup()
  local group = vim.api.nvim_create_augroup('launch_run', { clear = true })

  vim.api.nvim_create_autocmd('VimLeavePre', {
    group = group,
    callback = function() M.stop_all() end,
    desc = 'Stop all launch jobs before quitting',
  })
  vim.api.nvim_create_autocmd('BufReadPost', {
    group = group,
    callback = function(ev) mark_errors(ev.buf, launch_items()) end,
    desc = 'Draw the launch errors into the file',
  })
  -- Plain hex, which `hi clear` wipes.
  vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = set_highlights })
  set_highlights()
end

return M
