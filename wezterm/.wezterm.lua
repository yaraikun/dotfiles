local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- RENDERER & GLYPHS (isolates/fixes macOS dirty-rect ghost box over vertical dividers)
config.front_end = "Software"
config.custom_block_glyphs = false
config.default_cursor_style = "SteadyBlock"
config.cursor_blink_rate = 0

-- COLORS
config.color_scheme = 'rose-pine'
config.colors = {
    background = "black",
}

-- APPEARANCE
config.enable_tab_bar = false
config.window_decorations = "RESIZE"
config.use_resize_increments = false
-- config.window_background_opacity = 0.90
-- config.macos_window_background_blur = 20
config.window_padding = {
    left = 4,
    right = 4,
    top = 4,
    bottom = 4,
}

-- FONT
config.font = wezterm.font 'Fira Code'
config.font_size = 18.0

config.keys = {
  {
    key = ']',
    mods = 'CMD|SHIFT',
    action = wezterm.action.ToggleAlwaysOnTop,
  },
}

return config
