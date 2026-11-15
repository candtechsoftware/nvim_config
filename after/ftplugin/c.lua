vim.bo.shiftwidth = 2
vim.bo.tabstop = 2
vim.bo.softtabstop = 2
vim.bo.cinoptions = 't0,:s,l1,(0,Ws'
vim.bo.indentexpr = require('config.c_indent').indent
vim.bo.smartindent = false

-- The member menu after `.`/`->`/`::` when no LSP is attached (lua/config/keymaps.lua).
vim.bo.omnifunc = function(...) return require('config.c_complete').omnifunc(...) end
