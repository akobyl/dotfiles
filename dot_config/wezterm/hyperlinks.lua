local wezterm = require("wezterm")
local M = {}

function M.clean_url(text)
	local previous
	repeat
		previous = text
		text = text:gsub("[.,;:!?]+$", "")
		local _, opens = text:gsub("%(", "")
		local _, closes = text:gsub("%)", "")
		if closes > opens then
			text = text:gsub("%)$", "")
		end
	until previous == text
	return text
end

function M.open_url()
	return wezterm.action.QuickSelectArgs({
		label = "open URL",
		patterns = { [[https?://[^\s<>"'`\[\]{}]+]] },
		action = wezterm.action_callback(function(window, pane)
			local url = M.clean_url(window:get_selection_text_for_pane(pane))
			if url:match("^https?://") then
				wezterm.open_with(url)
			end
		end),
	})
end

function M.apply(config)
	config.hyperlink_rules = wezterm.default_hyperlink_rules()
	config.quick_select_patterns = {
		[[(?:https?|git|ssh|ftp|file)://[^\s<>"'`]+|git@[\w.-]+:[\w./-]+]],
		[[[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}]],
		[[\b[A-Z][A-Z0-9]+-\d+\b]],
		[[\b[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+\b]],
		[[\b[a-z][a-z0-9]*(?:_[a-z0-9]+)+\b]],
		[[\b[\w.-]+_\d{8}_\d{6}\.[\w]+\b]],
		[[(?:[~./]|[A-Za-z]:[\\/])[\w./\\~@:+-]+]],
		[[\b[A-Za-z0-9][A-Za-z0-9_.-]*\.[A-Za-z0-9]{1,16}\b]],
		[=['([^'\r\n]+)']=],
		[=["([^"\r\n]+)"]=],
		[=[`([^`\r\n]+)`]=],
		[[\b\w+(?:-\w+)+\b]],
	}
	config.mouse_bindings = {
		{
			event = { Down = { streak = 3, button = "Left" } },
			mods = "NONE",
			action = wezterm.action.SelectTextAtMouseCursor("SemanticZone"),
		},
	}
end

return M
