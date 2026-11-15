-- A compact, near-black take on the Jellybeans default terminal palette.
require('hh.palette_theme').apply('MinJelly', {
  bg = '#080808', bg1 = '#101010', bg2 = '#161616', bg3 = '#242424', bg4 = '#2e3038',
  fg = '#dedede', ui_dim = '#686868',
  selection = '#474e91', search_active = '#ffa560', search_inactive = '#3a3040',
  cursor = '#ffa560', cursor_insert = '#94b979', cursor_replace = '#e27373', bracket = '#ffffff',
  code_default = '#dedede', code_identifier = '#dedede', code_comment = '#929292',
  code_string = '#94b979', code_number = '#e27373', code_value = '#e27373',
  code_function = '#ffba7b', code_type = '#97bedc', code_keyword = '#97bedc',
  code_operation = '#00988e', code_punctuation = '#929292', code_highlight = '#ffba7b',
  code_warning = '#ffba7b', code_error = '#e27373', code_macro = '#97bedc',
  code_note = '#94b979', code_addition = '#94b979', code_deletion = '#e27373',
  region_addition = '#21301c', region_deletion = '#3a1d1d',
  text_cycle = { '#97bedc', '#94b979', '#ffba7b', '#00988e' },
})
