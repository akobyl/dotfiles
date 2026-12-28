local wezterm = require("wezterm")
local M = {}

local WEATHER_INTERVAL = 600 -- seconds between API refreshes

local wx = { lat = nil, lon = nil, geocode_failed = false, text = "", last_fetch = 0 }

local function urlencode(s)
	return (s:gsub("[^%w%-%_%.%~]", function(c)
		return string.format("%%%02X", string.byte(c))
	end))
end

local function http_json(url)
	local ok, result = pcall(function()
		local ok2, out = wezterm.run_child_process({ "curl", "-s", "--max-time", "5", url })
		if not ok2 or not out or out == "" then
			return nil
		end
		local ok3, data = pcall(wezterm.json_parse, out)
		return ok3 and data or nil
	end)
	return ok and result or nil
end

local function wx_geocode(location)
	-- Accept explicit "lat,lon"
	local lat, lon = location:match("^(-?%d+%.?%d*),(-?%d+%.?%d*)$")
	if lat and lon then
		return tonumber(lat), tonumber(lon)
	end
	-- US zip code
	if location:match("^%d%d%d%d%d$") then
		local d = http_json("https://api.zippopotam.us/us/" .. location)
		local p = d and d.places and d.places[1]
		if p then
			return tonumber(p["latitude"]), tonumber(p["longitude"])
		end
		return nil, nil
	end
	-- City name
	local d = http_json("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" .. urlencode(location))
	local r = d and d.results and d.results[1]
	if r then
		return r.latitude, r.longitude
	end
	return nil, nil
end

local function wx_refresh(location)
	if not wx.lat then
		if wx.geocode_failed then
			return
		end
		local lat, lon = wx_geocode(location)
		if lat and lon then
			wx.lat, wx.lon = lat, lon
		else
			wx.geocode_failed = true
			return
		end
	end
	local url = string.format(
		"https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s"
			.. "&current=temperature_2m,weather_code&temperature_unit=fahrenheit",
		wx.lat,
		wx.lon
	)
	local d = http_json(url)
	if d and d.current and d.current.temperature_2m then
		wx.text = string.format("%.0f°F", d.current.temperature_2m)
	end
end

local function weather_text(location)
	local now = os.time()
	if now - wx.last_fetch >= WEATHER_INTERVAL then
		wx.last_fetch = now
		pcall(wx_refresh, location)
	end
	return wx.text
end

M.text = weather_text
return M
