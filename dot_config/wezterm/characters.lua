local wezterm = require("wezterm")
local helpers = require("helpers")
local M = {}

function M.picker(window, pane, nerd)
	local choices = {}
	if nerd then
		local raw = helpers.read(wezterm.config_dir .. "/nerdfont_names.json")
		local ok, names = pcall(wezterm.json_parse, raw or "[]")
		if not ok then
			helpers.notify(window, "Could not read nerdfont_names.json.")
			return
		end
		for _, name in ipairs(names) do
			local glyph = wezterm.nerdfonts[name]
			if type(glyph) == "string" then
				table.insert(choices, { id = glyph, label = glyph .. "  " .. name })
			end
		end
		table.sort(choices, function(a, b)
			return a.label < b.label
		end)
	else
		local raw = helpers.read(wezterm.config_dir .. "/emoji.json")
		local ok, data = pcall(wezterm.json_parse, raw or "[]")
		if not ok then
			helpers.notify(window, "Could not read emoji.json.")
			return
		end
		choices = data
	end
	window:perform_action(
		wezterm.action.InputSelector({
			title = nerd and "Nerd Font icons → clipboard" or "Emoji → clipboard",
			fuzzy = true,
			choices = choices,
			action = wezterm.action_callback(function(win, _, glyph)
				if glyph then
					win:copy_to_clipboard(glyph, "Clipboard")
				end
			end),
		}),
		pane
	)
end

return M
