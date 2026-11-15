-- Port of the active ef-dream theme from ~/Gits/dotemacs.
-- Includes that config's bg-main, bg-hl-line, mode-line, and yellow-cooler overrides.
require('hh.palette_theme').apply('ef-dream', {
  bg = '#131015', bg1 = '#232025', bg2 = '#2e2a31', bg3 = '#412f4f', bg4 = '#3b393e',
  fg = '#efd5c5', ui_dim = '#8f8886',
  selection = '#544a50', search_active = '#8f665f', search_inactive = '#4f509f',
  cursor = '#f3c09a', cursor_insert = '#51b04f', cursor_replace = '#ff6f6f', bracket = '#885566',
  bar_fg = '#f2ddcf', bar_bg = '#472b00', bar_nc_fg = '#8f8886', bar_nc_bg = '#232025',
  code_default = '#efd5c5', code_identifier = '#ffaacf', code_comment = '#a0a0cf',
  code_string = '#f3a0a0', code_number = '#80aadf', code_value = '#80aadf',
  code_function = '#8fcfd0', code_type = '#a9c99f', code_keyword = '#deb07a',
  code_operation = '#6fb3c0', code_punctuation = '#b0a0cf', code_highlight = '#deb07a',
  code_warning = '#d09950', code_error = '#f498c0', code_macro = '#65c5a8',
  code_note = '#6fb3c0', code_addition = '#a0d0f0', code_deletion = '#f0bfcf',
  region_addition = '#16383f', region_deletion = '#4a2034',
  scope_bgs = { '#232025', '#322f34', '#3b393e', '#412f4f', '#3a373c' },
  text_cycle = { '#deb07a', '#ffaacf', '#80aadf', '#e47980', '#d0b0ff', '#3fc489', '#6fb3c0', '#c0b24f' },
})
