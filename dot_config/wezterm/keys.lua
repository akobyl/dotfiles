local wezterm = require("wezterm")
local helpers = require("helpers")
local colors = require("colors")
local fonts = require("fonts")
local tabs = require("tabs")
local features = require("features")
local hyperlinks = require("hyperlinks")
local characters = require("characters")
local act = wezterm.action
local M = {}

local function choose_project(window, pane)
	local choices = {}
	for _, base in ipairs({ wezterm.home_dir .. "/dev", wezterm.home_dir .. "/dev/gamez" }) do
		local ok, entries = pcall(wezterm.read_dir, base)
		if ok then
			for _, path in ipairs(entries) do
				-- A directory can be read; a regular file cannot. No shell interpolation.
				if pcall(wezterm.read_dir, path) then
					table.insert(choices, { id = path, label = helpers.short_path(path) })
				end
			end
		end
	end
	table.sort(choices, function(a, b)
		return a.label < b.label
	end)
	window:perform_action(
		act.InputSelector({
			title = "Projects",
			choices = choices,
			fuzzy = true,
			action = wezterm.action_callback(function(win, current_pane, path)
				if path then
					win:perform_action(
						act.SwitchToWorkspace({
							name = path:match("([^/]+)$"),
							spawn = { cwd = path, domain = { DomainName = "local" } },
						}),
						current_pane
					)
				end
			end),
		}),
		pane
	)
end

local function copy_output(window, pane)
	local zones = pane:get_semantic_zones("Output")
	if #zones == 0 then
		helpers.notify(window, "No command output zone found. Open a new shell with WezTerm shell integration.")
		return
	end
	window:copy_to_clipboard(pane:get_text_from_semantic_zone(zones[#zones]), "Clipboard")
end

local function rename_tab(window, pane)
	window:perform_action(
		act.PromptInputLine({
			description = "Tab name:",
			action = wezterm.action_callback(function(win, _, name)
				if name then
					win:active_tab():set_title(name)
				end
			end),
		}),
		pane
	)
end

local function rotate_theme(window)
	local current = features.read().colorscheme
	colors.select(window, current == "Ayu Light (Gogh)" and "DanQing (base16)" or "Ayu Light (Gogh)")
end

function M.apply(config)
	local is_mac = wezterm.target_triple:find("darwin") ~= nil
	local mod = is_mac and "CMD" or "CTRL|SHIFT"
	config.leader = { key = "/", mods = "CTRL", timeout_milliseconds = 1000 }
	config.keys = {
		{ key = "t", mods = "LEADER", action = act.EmitEvent("toggle-tabbar") },
		{ key = "T", mods = "CTRL|ALT", action = act.EmitEvent("toggle-tabbar") },
		{ key = "n", mods = "CTRL|ALT", action = wezterm.action_callback(rotate_theme) },
		{ key = "p", mods = "LEADER", action = wezterm.action_callback(choose_project) },
		{ key = "f", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
		{ key = "w", mods = "LEADER", action = act.CloseCurrentPane({ confirm = true }) },
		{ key = "r", mods = "LEADER", action = wezterm.action_callback(rename_tab) },
		{
			key = "s",
			mods = "LEADER",
			action = wezterm.action_callback(function(w, p)
				colors.picker(w, p, false)
			end),
		},
		{
			key = "S",
			mods = "LEADER|SHIFT",
			action = wezterm.action_callback(function(w, p)
				colors.picker(w, p, true)
			end),
		},
		{
			key = "m",
			mods = "LEADER",
			action = wezterm.action_callback(function(w, p)
				colors.picker(w, p, false)
			end),
		},
		{
			key = "M",
			mods = "LEADER|SHIFT",
			action = wezterm.action_callback(function(w, p)
				colors.picker(w, p, true)
			end),
		},
		{ key = "d", mods = "LEADER", action = wezterm.action_callback(colors.toggle) },
		{ key = "P", mods = "LEADER|SHIFT", action = wezterm.action_callback(features.toggle_padding) },
		{ key = "F", mods = "LEADER|SHIFT", action = wezterm.action_callback(fonts.picker) },
		{
			key = "T",
			mods = "LEADER|SHIFT",
			action = wezterm.action_callback(function(win, pane)
				win:perform_action(act.SendString(wezterm.strftime("%Y-%m-%d")), pane)
			end),
		},
		{ key = "u", mods = "LEADER", action = hyperlinks.open_url() },
		{
			key = "y",
			mods = "LEADER",
			action = wezterm.action_callback(function(win, pane)
				win:copy_to_clipboard(pane:get_lines_as_text(pane:get_dimensions().scrollback_rows), "Clipboard")
			end),
		},
		{
			key = "e",
			mods = "LEADER",
			action = wezterm.action_callback(function(w, p)
				characters.picker(w, p, false)
			end),
		},
		{
			key = "n",
			mods = "LEADER",
			action = wezterm.action_callback(function(w, p)
				characters.picker(w, p, true)
			end),
		},
		{ key = "a", mods = "LEADER", action = wezterm.action_callback(tabs.save_bookmark) },
		{ key = "o", mods = "LEADER", action = wezterm.action_callback(tabs.open_bookmark) },
		{
			key = "t",
			mods = mod,
			action = wezterm.action_callback(function(win, pane)
				local cwd = helpers.cwd(pane)
				win:perform_action(act.SpawnCommandInNewTab(cwd and { cwd = cwd } or {}), pane)
			end),
		},
		{
			key = "d",
			mods = mod,
			action = wezterm.action_callback(function(win, pane)
				local cwd = helpers.cwd(pane)
				local split = { direction = "Right" }
				if cwd then
					split.command = { cwd = cwd }
				end
				win:perform_action(act.SplitPane(split), pane)
			end),
		},
		{
			key = "d",
			mods = is_mac and "CMD|SHIFT" or "CTRL|ALT|SHIFT",
			action = wezterm.action_callback(function(win, pane)
				local cwd = helpers.cwd(pane)
				local split = { direction = "Down" }
				if cwd then
					split.command = { cwd = cwd }
				end
				win:perform_action(act.SplitPane(split), pane)
			end),
		},
		{ key = "z", mods = mod, action = act.TogglePaneZoomState },
		{ key = "y", mods = is_mac and "CMD|SHIFT" or mod, action = wezterm.action_callback(copy_output) },
		{ key = "w", mods = is_mac and "CMD|SHIFT" or mod, action = act.CloseCurrentPane({ confirm = true }) },
		{ key = "[", mods = "ALT", action = act.ActivateTabRelative(-1) },
		{ key = "]", mods = "ALT", action = act.ActivateTabRelative(1) },
	}
	for index = 1, 9 do
		table.insert(config.keys, { key = tostring(index), mods = "ALT", action = act.ActivateTab(index - 1) })
	end
end

return M
