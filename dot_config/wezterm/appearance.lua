local wezterm = require("wezterm")
local features = require("features")
local colors = require("colors")
local M = {}

function M.apply(config)
	local data = features.read()
	local schemes = wezterm.get_builtin_color_schemes()
	local name = schemes[data.colorscheme] and data.colorscheme or "Afterglow (Gogh)"
	local light = colors.is_light(name)
	local palette = schemes[name]
	config.color_scheme = name
	config.font = wezterm.font(data.font, { weight = light and "DemiBold" or "Regular" })
	config.font_size = data.font_size
	config.harfbuzz_features = { "liga=1", "zero" }
	config.window_padding = data.padding
	config.use_fancy_tab_bar = false
	config.tab_bar_at_bottom = true
	config.tab_max_width = 32
	config.hide_tab_bar_if_only_one_tab = true
	config.show_new_tab_button_in_tab_bar = true
	local bg = wezterm.color.parse(palette.background)
	config.colors = {
		tab_bar = {
			background = palette.background,
			inactive_tab_edge = palette.background,
			new_tab = { bg_color = palette.background, fg_color = palette.foreground },
			new_tab_hover = {
				bg_color = tostring(light and bg:darken(0.1) or bg:lighten(0.1)),
				fg_color = palette.foreground,
			},
		},
	}
end

return M
