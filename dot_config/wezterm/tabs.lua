local wezterm = require("wezterm")
local helpers = require("helpers")
local M = {}
local cached_paths = {}
local dark = {
	"#7c3aed",
	"#dc2626",
	"#ea580c",
	"#0284c7",
	"#16a34a",
	"#ca8a04",
	"#db2777",
	"#0d9488",
	"#4f46e5",
	"#65a30d",
	"#9333ea",
	"#0891b2",
	"#be123c",
	"#b45309",
	"#2563eb",
	"#059669",
}
local light = {
	"#d9c4f5",
	"#f4babb",
	"#f6c9aa",
	"#b4d9ee",
	"#b8e1be",
	"#e9dba7",
	"#f1bedb",
	"#b2ded8",
	"#c9c6f0",
	"#d1e5ac",
	"#e1c1ee",
	"#b4dfe9",
	"#efbacb",
	"#ebc9aa",
	"#bed0f2",
	"#b3e0cc",
}

function M.title(tab)
	if tab.tab_title and tab.tab_title ~= "" then
		return tab.tab_title
	end
	local proc = tab.active_pane.foreground_process_name
	proc = proc and proc:match("([^/\\]+)$")
	if proc and proc ~= "wslhost.exe" then
		return proc
	end
	return tab.active_pane.title or ""
end

function M.format(tab, _, _, config, hover, max_width)
	local uri = tab.active_pane.current_working_dir
	local cwd = uri and uri.file_path
	if cwd and not cwd:match("^/%a:/") then
		cached_paths[tab.tab_id] = cwd
	end
	local key = cached_paths[tab.tab_id] or tostring(tab.tab_id)
	local hash = 5381
	for i = 1, #key do
		hash = (hash * 33 + key:byte(i)) % 2147483647
	end
	local bg = config.resolved_palette.background
	local _, _, lightness = wezterm.color.parse(bg):hsla()
	local is_light = lightness > 0.5
	local palette = is_light and light or dark
	local color = wezterm.color.parse(palette[hash % #palette + 1])
	if tab.is_active then
		color = is_light and color:darken(0.12) or color:lighten(0.15)
	elseif hover then
		color = is_light and color:darken(0.05) or color:lighten(0.07)
	end
	local prefix = string.format(" %d: ", tab.tab_index + 1)
	local text = prefix .. wezterm.truncate_right(M.title(tab), math.max(0, max_width - #prefix - 1)) .. " "
	return {
		{ Background = { Color = tostring(color) } },
		{ Foreground = { Color = is_light and "#202020" or "#ffffff" } },
		{ Attribute = { Intensity = tab.is_active and "Bold" or "Normal" } },
		{ Text = text },
	}
end

-- Keep bookmarks beside the config, but separate from chezmoi-managed preferences.
M.bookmarks_path = wezterm.config_dir .. "/tab_bookmarks.json"

function M.read_bookmarks()
	local raw = helpers.read(M.bookmarks_path)
	if not raw then
		return {}
	end
	local ok, data = pcall(wezterm.json_parse, raw)
	if not ok or type(data) ~= "table" then
		return nil
	end
	for name, entry in pairs(data) do
		if
			type(name) ~= "string"
			or type(entry) ~= "table"
			or type(entry.cwd) ~= "string"
			or type(entry.domain) ~= "string"
		then
			return nil
		end
	end
	return data
end

function M.save_bookmark(window, pane)
	local cwd = helpers.cwd(pane)
	if not cwd then
		helpers.notify(window, "No working directory reported by this pane.")
		return
	end
	local domain = pane:get_domain_name()
	window:perform_action(
		wezterm.action.PromptInputLine({
			description = "Bookmark name (same name replaces the previous bookmark):",
			action = wezterm.action_callback(function(win, _, name)
				if not name or name:match("^%s*$") then
					return
				end
				local data = M.read_bookmarks()
				if not data then
					helpers.notify(win, "Invalid tab_bookmarks.json; file left intact.")
					return
				end
				data[name] = { cwd = cwd, domain = domain }
				local ok, err = helpers.write(M.bookmarks_path, wezterm.json_encode(data))
				if not ok then
					helpers.notify(win, "Could not save bookmark: " .. tostring(err))
				end
			end),
		}),
		pane
	)
end

function M.open_bookmark(window, pane)
	local data = M.read_bookmarks()
	if not data then
		helpers.notify(window, "Invalid tab_bookmarks.json; file left intact.")
		return
	end
	local choices = {}
	for name, entry in pairs(data) do
		table.insert(
			choices,
			{ id = name, label = name .. "  ·  " .. helpers.short_path(entry.cwd) .. "  [" .. entry.domain .. "]" }
		)
	end
	table.sort(choices, function(a, b)
		return a.id < b.id
	end)
	if #choices == 0 then
		helpers.notify(window, "No bookmarks yet. Save one with Leader+a.")
		return
	end
	window:perform_action(
		wezterm.action.InputSelector({
			title = "Tab bookmarks",
			fuzzy = true,
			choices = choices,
			action = wezterm.action_callback(function(win, current_pane, name)
				if not name then
					return
				end
				local entry = data[name]
				win:perform_action(
					wezterm.action.SpawnCommandInNewTab({
						cwd = entry.cwd,
						domain = { DomainName = entry.domain },
					}),
					current_pane
				)
			end),
		}),
		pane
	)
end

function M.apply()
	wezterm.on("format-tab-title", M.format)
	wezterm.on("toggle-tabbar", function(window)
		local overrides = window:get_config_overrides() or {}
		local config = window:effective_config()
		-- Toggle visibility for a single tab without taking tabs away in multi-tab windows.
		overrides.enable_tab_bar = true
		overrides.hide_tab_bar_if_only_one_tab = not config.hide_tab_bar_if_only_one_tab
		window:set_config_overrides(overrides)
	end)
end

return M
