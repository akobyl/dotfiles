local wezterm = require("wezterm")
local M = {}

function M.run(args)
	local ok, success, stdout, stderr = pcall(wezterm.run_child_process, args)
	if not ok then
		return false, "", tostring(success)
	end
	return success, stdout, stderr
end

function M.cwd(pane)
	local uri = pane:get_current_working_dir()
	local path = uri and uri.file_path
	if path and not path:match("^/%a:/") then
		return path
	end
end

function M.short_path(path)
	local home = wezterm.home_dir
	if path == home then
		return "~"
	end
	if path:sub(1, #home + 1) == home .. "/" then
		return "~" .. path:sub(#home + 1)
	end
	return path
end

function M.read(path)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

function M.write(path, text)
	local file, err = io.open(path .. ".tmp", "w")
	if not file then
		return nil, err
	end
	local ok, write_err = file:write(text)
	local closed, close_err = file:close()
	if not ok or not closed then
		os.remove(path .. ".tmp")
		return nil, write_err or close_err
	end
	local renamed, rename_err = os.rename(path .. ".tmp", path)
	if not renamed then
		os.remove(path .. ".tmp")
		return nil, rename_err
	end
	return true
end

function M.notify(window, message)
	wezterm.log_warn(message)
	window:toast_notification("WezTerm", message, nil, 4000)
end

return M
