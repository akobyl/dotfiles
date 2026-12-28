local wezterm = require("wezterm")
local helpers = require("helpers")
local M = { globals_path = wezterm.config_dir .. "/globals.toml" }

wezterm.add_to_config_reload_watch_list(M.globals_path)

function M.read()
	local text = helpers.read(M.globals_path)
	local ok, data = pcall(wezterm.serde.toml_decode, text or "")
	if not ok then
		wezterm.log_warn("Invalid globals.toml; using defaults: " .. tostring(data))
		data = {}
	end
	if type(data.colorscheme) ~= "string" then
		data.colorscheme = "Afterglow (Gogh)"
	end
	if type(data.font) ~= "string" then
		data.font = "FiraCode Nerd Font"
	end
	if type(data.font_size) ~= "number" or data.font_size < 6 then
		data.font_size = 13
	end
	if type(data.padding) ~= "table" then
		data.padding = {}
	end
	for _, side in ipairs({ "left", "right", "top", "bottom" }) do
		if type(data.padding[side]) ~= "number" or data.padding[side] < 0 then
			data.padding[side] = 0
		end
	end
	return data
end

function M.update(window, change)
	-- Re-read for each action so changes from another window are retained.
	local raw = helpers.read(M.globals_path)
	if raw then
		local valid = pcall(wezterm.serde.toml_decode, raw)
		if not valid then
			helpers.notify(window, "Fix globals.toml before saving settings; the file was left intact.")
			return false
		end
	end
	local data = M.read()
	change(data)
	local ok, err = helpers.write(M.globals_path, wezterm.serde.toml_encode_pretty(data))
	if not ok then
		helpers.notify(window, "Could not save settings: " .. tostring(err))
		return false
	end
	-- Remove overrides left by the previous config's nonpersistent pickers.
	local overrides = window:get_config_overrides() or {}
	overrides.color_scheme, overrides.colors, overrides.font, overrides.window_padding = nil, nil, nil, nil
	window:set_config_overrides(overrides)
	window:perform_action(wezterm.action.ReloadConfiguration, window:active_pane())
	return true
end

function M.toggle_padding(window)
	M.update(window, function(data)
		local size = data.padding.top == 0 and 10 or 0
		data.padding = { left = size, right = size, top = size, bottom = size }
	end)
end

return M
