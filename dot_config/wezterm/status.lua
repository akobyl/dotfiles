local wezterm = require("wezterm")
local helpers = require("helpers")
local weather = require("weather")
local M = {}
local branches = {}
local rendered = {}
local clocks = { "🕛", "🕐", "🕑", "🕒", "🕓", "🕔", "🕕", "🕖", "🕗", "🕘", "🕙", "🕚" }
local halves = { "🕧", "🕜", "🕝", "🕞", "🕟", "🕠", "🕡", "🕢", "🕣", "🕤", "🕥", "🕦" }

function M.branch(cwd, domain)
	-- A remote OSC 7 path must never be passed to the local git process.
	if not cwd or domain ~= "local" then
		return ""
	end
	local now = os.time()
	local cached = branches[cwd]
	if cached and now - cached.time < 10 then
		return cached.text
	end
	local ok, out = helpers.run({ "git", "-C", cwd, "rev-parse", "--abbrev-ref", "HEAD" })
	local text = ok and out:gsub("%s+$", "") or ""
	if text == "HEAD" then
		text = ""
	end
	branches[cwd] = { time = now, text = text }
	-- Avoid retaining paths indefinitely as workspaces come and go.
	for path, item in pairs(branches) do
		if now - item.time > 600 then
			branches[path] = nil
		end
	end
	return text
end

function M.apply(config)
	config.status_update_interval = 1000
	local ok, local_config = pcall(require, "local_config")
	local location = ok and local_config.location or "New York"
	wezterm.on("update-status", function(window, pane)
		local left, right = {}, {}
		local cwd = helpers.cwd(pane)
		if cwd then
			table.insert(right, helpers.short_path(cwd))
		end
		local branch = M.branch(cwd, pane:get_domain_name())
		if branch ~= "" then
			table.insert(right, " " .. branch)
		end
		local weather_ok, text = pcall(weather.text, location)
		if weather_ok and text ~= "" then
			table.insert(right, text)
		end
		local battery_ok, batteries = pcall(wezterm.battery_info)
		if battery_ok then
			for _, battery in ipairs(batteries) do
				table.insert(
					right,
					string.format(
						"%s %.0f%%",
						battery.state == "Charging" and "󰂄" or "󰁹",
						battery.state_of_charge * 100
					)
				)
			end
		end
		local now = os.date("*t")
		table.insert(right, (now.min >= 30 and halves or clocks)[now.hour % 12 + 1] .. " " .. os.date("%H:%M"))
		local fg = window:effective_config().resolved_palette.foreground
		local function format(parts)
			if #parts == 0 then
				return ""
			end
			return wezterm.format({
				{ Foreground = { Color = fg } },
				{ Text = "  " .. table.concat(parts, " | ") .. "  " },
			})
		end
		local l, r = format(left), format(right)
		local id = window:window_id()
		local old = rendered[id] or {}
		if old.left ~= l then
			window:set_left_status(l)
		end
		if old.right ~= r then
			window:set_right_status(r)
		end
		rendered[id] = { left = l, right = r }
	end)
end

return M
