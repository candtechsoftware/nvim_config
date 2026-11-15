-- Jon Blow's Emacs nostalgia colors, from
-- ~/gits/focus/config/themes/jblow-nostalgia.focus-theme and
-- ~/gits/coder/4coder-non-source/themes/theme-nostalgia.4coder: tan text on
-- gray, yellow comments, white keywords, pale green types, aquamarine values.
require('hh.palette_theme').apply('lb', {
  bg = '#292929', bg1 = '#1a1a1a', bg2 = '#1a1a1a', bg3 = '#1a1a1a',
  fg = '#d3b58d', ui_dim = '#87919d',
  cursor = '#89e2a1', cursor_insert = '#f8ad34', cursor_replace = '#ff0000', cursor_fg = '#1a1a1a',
  selection = '#0000ff', search_active = '#cd6889', search_inactive = '#484648',
  bracket = '#fcedfc',
  code_identifier = '#bfc9db', code_comment = '#ffff00',
  code_string = '#bebebe', code_number = '#d699b5', code_value = '#7fffd4',
  code_function = '#d3b58d', code_type = '#98fb98', code_keyword = '#ffffff',
  code_operation = '#d3b58d', code_punctuation = '#d3b58d', code_highlight = '#d89b75',
  code_warning = '#e4d97d', code_error = '#ff0000', code_macro = '#e0ad82',
  code_note = '#e0ad82', code_addition = '#33b333', code_deletion = '#e64d4d',
  region_addition = '#226022', region_deletion = '#772222',
  -- theme-nostalgia.4coder's back_cycle, from its first tint.
  scope_bgs = { '#2e2d2b', '#33312d', '#38352f', '#3d3931', '#423d33' }, scope_mix = 1,
})
