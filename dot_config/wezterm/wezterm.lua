local wezterm = require("wezterm")
package.path = wezterm.config_dir .. "/?.lua;" .. package.path
local config = wezterm.config_builder()

-- Keep WSL defaults restricted to the Windows frontend.
if wezterm.target_triple:find("windows") then
	config.default_domain = "WSL:Ubuntu-22.04"
	config.default_prog = { "wsl" }
	config.default_cwd = "\\\\wsl.localhost\\Ubuntu-22.04\\home\\andy"
	config.allow_win32_input_mode = false
	config.wsl_domains = {
		{
			name = "WSL:Ubuntu-22.04",
			distribution = "Ubuntu-22.04",
			username = "andy",
			default_cwd = "~",
		},
	}
end

config.audible_bell = "Disabled"
config.visual_bell = { fade_in_duration_ms = 0, fade_out_duration_ms = 0 }

require("appearance").apply(config)
require("tabs").apply()
require("status").apply(config)
require("hyperlinks").apply(config)
require("keys").apply(config)

return config
