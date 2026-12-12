-- Applies ~/.omp/agent/current-theme to both Tern pins as soon as tdark/tlight write it.
-- Both pins: macOS appearance must not override an explicit switch.

local POLL_MS = 200
local last_err = nil
local last = nil

local function marker_path()
	local home = tern.getenv("HOME")
	if home == nil or home == "" then
		home = "/Users/ankitg"
	end
	return home .. "/.omp/agent/current-theme"
end

local function read_marker()
	local path = marker_path()
	if not tern.fs.exists(path) then
		return nil
	end
	local ok, text = pcall(function()
		return tern.fs.read(path, 256)
	end)
	if not ok or type(text) ~= "string" then
		return nil
	end
	text = (text:gsub("%s+$", ""))
	if text == "" then
		return nil
	end
	return text
end

local function apply(cx, theme)
	if cx == nil or theme == nil or theme == last then
		return
	end
	local ok, err = pcall(function()
		cx.settings:set("theme_light", theme)
		cx.settings:set("theme_dark", theme)
	end)
	if ok then
		last = theme
		tern.log.info("theme-sync applied", theme)
	elseif err ~= last_err then
		last_err = err
		tern.log.warn("theme-sync failed", theme, err)
	end
end

local function tick(cx)
	apply(cx, read_marker())
	tern.timer(POLL_MS, tick)
end

tern.on("window_start", function(cx)
	tick(cx)
end)
-- Reload does not re-fire window_start. Start from this window VM too.
tern.timer(50, tick)
