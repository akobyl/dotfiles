local wezterm = require("wezterm")
local features = require("features")
local helpers = require("helpers")
local M = {}
local schemes = wezterm.get_builtin_color_schemes()

M.curated = {
	"Afterglow (Gogh)",
	"Gruvbox Dark (Gogh)",
	"Gruvbox Light",
	"Gruvbox dark, hard (base16)",
	"Gruvbox dark, soft (base16)",
	"Solarized Dark (Gogh)",
	"Solarized Light (Gogh)",
	"Everforest Dark (Gogh)",
	"Everforest Light (Gogh)",
	"Dracula (Official)",
	"Tokyo Night",
	"Tokyo Night Storm",
	"Tokyo Night Light (Gogh)",
	"Catppuccin Mocha",
	"Catppuccin Macchiato",
	"Catppuccin Frappe",
	"Catppuccin Latte",
	"Monokai Pro (Gogh)",
	"OneDark (base16)",
	"One Light (Gogh)",
	"Nord (Gogh)",
	"rose-pine",
	"rose-pine-moon",
	"rose-pine-dawn",
	"Kanagawa (Gogh)",
	"Ayu Dark (Gogh)",
	"Ayu Mirage (Gogh)",
	"Ayu Light (Gogh)",
	"DanQing (base16)",
	"Tomorrow Night (Gogh)",
}

function M.is_light(scheme)
	local palette = schemes[scheme]
	if not palette or not palette.background then
		return false
	end
	local _, _, lightness = wezterm.color.parse(palette.background):hsla()
	return lightness > 0.5
end

function M.select(window, name)
	if not schemes[name] then
		return
	end
	features.update(window, function(data)
		data.colorscheme = name
		data[M.is_light(name) and "light_scheme" or "dark_scheme"] = name
	end)
end

function M.toggle(window)
	local data = features.read()
	M.select(
		window,
		M.is_light(data.colorscheme) and (data.dark_scheme or "Gruvbox Dark (Gogh)")
			or (data.light_scheme or "Solarized Light (Gogh)")
	)
end

function M.names(curated)
	local names = {}
	if curated then
		for _, name in ipairs(M.curated) do
			if schemes[name] then
				table.insert(names, name)
			end
		end
	else
		for name in pairs(schemes) do
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function M.native_picker(window, pane, curated)
	local choices = {}
	for _, name in ipairs(M.names(curated)) do
		table.insert(choices, { id = name, label = name })
	end
	window:perform_action(
		wezterm.action.InputSelector({
			title = "Color schemes",
			choices = choices,
			fuzzy = true,
			action = wezterm.action_callback(function(win, _, name)
				if name then
					M.select(win, name)
				end
			end),
		}),
		pane
	)
end

function M.picker(window, pane, curated)
	-- Run beside the config, even when the active pane is on a remote host.
	local python_ok = helpers.run({ "python3", "--version" })
	local fzf = "fzf"
	local fzf_ok = helpers.run({ fzf, "--version" })
	if not fzf_ok then
		fzf = wezterm.home_dir .. "/.fzf/bin/fzf"
		fzf_ok = helpers.run({ fzf, "--version" })
	end
	if not python_ok or not fzf_ok or wezterm.target_triple:find("windows") then
		M.native_picker(window, pane, curated)
		return
	end
	local entries = {}
	for _, name in ipairs(M.names(curated)) do
		local scheme = schemes[name]
		table.insert(entries, {
			name = name,
			background = scheme.background,
			foreground = scheme.foreground,
			ansi = scheme.ansi,
			brights = scheme.brights,
		})
	end
	local path = os.tmpname()
	local file, err = io.open(path, "w")
	if not file then
		helpers.notify(window, "Preview unavailable: " .. tostring(err))
		M.native_picker(window, pane, curated)
		return
	end
	file:write(wezterm.json_encode(entries))
	file:close()
	local ok, split_err = pcall(function()
		local split = pane:split({
			direction = "Bottom",
			size = 0.5,
			domain = { DomainName = "local" },
			args = { "python3", wezterm.config_dir .. "/scripts/scheme_picker.py", "--fzf", fzf, "--data", path },
			cwd = wezterm.config_dir,
		})
		split:activate()
		split:tab():set_zoomed(true)
	end)
	if not ok then
		os.remove(path)
		helpers.notify(window, "Preview unavailable: " .. tostring(split_err))
		M.native_picker(window, pane, curated)
	end
end

wezterm.on("user-var-changed", function(window, _, name, value)
	if name == "color_scheme" then
		M.select(window, value)
	end
end)

return M
