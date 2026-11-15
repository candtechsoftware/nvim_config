-- While an fff picker is open, every ordinary window is drawn in one flat,
-- recessed tone so the results are all that reads. The tone is the
-- colorscheme's HHDim fg, else its Comment fg.
local M = {}

local ns = vim.api.nvim_create_namespace('hh_dim')

local function apply(hl_ns)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    -- Floats are the picker itself.
    if vim.api.nvim_win_get_config(win).relative == '' then
      vim.api.nvim_win_set_hl_ns(win, hl_ns)
    end
  end
end

-- Built when the picker opens, so it covers groups defined after the colorscheme.
local function build()
  local fg = vim.api.nvim_get_hl(0, { name = 'HHDim', link = false }).fg
    or vim.api.nvim_get_hl(0, { name = 'Comment', link = false }).fg
  for group in pairs(vim.api.nvim_get_hl(0, {})) do
    vim.api.nvim_set_hl(ns, group, { fg = fg })
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup('HHDim', { clear = true })
  vim.api.nvim_create_autocmd('FileType', {
    group = group,
    pattern = 'fff_input',
    callback = function(ev)
      build()
      apply(ns)
      -- fff wipes the input buffer on every way the picker closes.
      vim.api.nvim_create_autocmd('BufWinLeave', {
        group = group,
        buf = ev.buf,
        once = true,
        callback = function() apply(0) end,
      })
    end,
  })
end

return M
