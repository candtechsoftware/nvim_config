-- Tsoding's gruber-darker, from rexim/gruber-darker-theme.el and
-- ~/gits/focus/config/themes/gruber-darker.focus-theme. The Emacs faces win
-- where they differ: niagara blue functions, quartz types, constants and
-- preprocessor, numbers left as text.
require('hh.palette_theme').apply('tsoding', {
  bg = '#181818', bg1 = '#101010', bg2 = '#282828', bg3 = '#282828',
  fg = '#e4e4ef', ui_dim = '#52494e',
  bar_fg = '#ffffff', bar_bg = '#282828', bar_nc_fg = '#95a99f', bar_nc_bg = '#282828',
  cursor = '#ffdd33', cursor_insert = '#73c936', cursor_replace = '#f43841',
  selection = '#484848', search_active = '#f5f5f5', search_inactive = '#565f73',
  bracket = '#ffdd33',
  code_identifier = '#e4e4ef', code_comment = '#cc8c3c',
  code_string = '#73c936', code_number = '#e4e4ef', code_value = '#95a99f',
  code_function = '#96a6c8', code_type = '#95a99f', code_keyword = '#ffdd33',
  code_operation = '#e4e4ef', code_punctuation = '#e4e4ef', code_highlight = '#ffdd33',
  code_warning = '#ffdd33', code_error = '#f43841', code_macro = '#95a99f',
  code_note = '#96a6c8', code_addition = '#73c936', code_deletion = '#f43841',
  region_addition = '#226022', region_deletion = '#772222',
  scope_bgs = { '#1c1c1c', '#202020', '#242424', '#282828' }, scope_mix = 1,
})
