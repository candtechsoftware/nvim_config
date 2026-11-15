-- Port of rexim's canonical Gruber Darker (Tsoding) Emacs theme.
require('hh.palette_theme').apply('tsoding', {
  bg = '#101010', bg1 = '#181818', bg2 = '#282828', bg3 = '#383838', bg4 = '#453d41',
  fg = '#e4e4ef', ui_dim = '#52494e',
  selection = '#484848', search_active = '#f5f5f5', search_inactive = '#565f73',
  cursor = '#ffdd33', cursor_insert = '#73c936', cursor_replace = '#f43841', bracket = '#f4f4ff',
  code_default = '#e4e4ef', code_identifier = '#f4f4ff', code_comment = '#cc8c3c',
  code_string = '#73c936', code_number = '#95a99f', code_value = '#95a99f',
  code_function = '#e4e4ef', code_type = '#95a99f', code_keyword = '#ffdd33',
  code_operation = '#e4e4ef', code_punctuation = '#e4e4ef', code_highlight = '#ffdd33',
  code_warning = '#cc8c3c', code_error = '#ff4f58', code_macro = '#95a99f',
  code_note = '#96a6c8', code_addition = '#73c936', code_deletion = '#ff4f58',
  region_addition = '#26371e', region_deletion = '#462225',
  text_cycle = { '#ffdd33', '#73c936', '#cc8c3c', '#95a99f' },
})
