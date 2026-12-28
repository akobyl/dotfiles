local wezterm = require("wezterm")
local features = require("features")
local M = {}
local helpers = require("helpers")

function M.picker(window, pane)
	local ok, output = helpers.run({ "fc-list", "--format", "%{family}\n" })
	local families = {}
	if ok then
		for line in output:gmatch("[^\r\n]+") do
			for family in line:gmatch("[^,]+") do
				if family:find("Nerd Font", 1, true) then
					families[family] = true
				end
			end
		end
	end
	-- fontconfig is not available on every platform; the current font always is selectable.
	families[features.read().font] = true
	local choices = {}
	for family in pairs(families) do
		table.insert(choices, { id = family, label = family })
	end
	table.sort(choices, function(a, b)
		return a.label < b.label
	end)
	window:perform_action(
		wezterm.action.InputSelector({
			title = "Installed Nerd Fonts",
			fuzzy = true,
			choices = choices,
			action = wezterm.action_callback(function(win, _, family)
				if family then
					features.update(win, function(data)
						data.font = family
					end)
				end
			end),
		}),
		pane
	)
end

return M
