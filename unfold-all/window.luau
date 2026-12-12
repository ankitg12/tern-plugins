--!strict
-- Unfold all: force-expand everything Tern would fold so the user sees
-- whatever is going to the LLM (thoughts, tool calls + results, clamps).
--
-- Config (all on by default; set any to false to opt out):
--   ~/.config/tern/unfold-all.lua
--     return { thoughts = true, tools = true, outputs = true, work = true }
-- Parsed line-wise (`key = false`); missing file or keys mean "unfold".
-- NOTE: injected via cx.css, which reaches window surfaces only. The web
-- tab runs no window entry, so it keeps Tern's native folding.

local AREAS = { "thoughts", "tools", "outputs", "work" }

local CSS_THOUGHTS = [[
.sf-rail > .sf-step:not(.sf-step-open) > .md { display: block !important; }
.sf-section-body > .sf-rail > .sf-step:not(.sf-step-open) > .sf-step-head > .md > p {
  line-clamp: none !important;
  -webkit-line-clamp: unset !important;
}
]]

local CSS_TOOLS = [[
.sf-tool-body { display: block !important; max-height: none !important; }
.sf-tool-body .md > p, .sf-tool-body .sf-code {
  line-clamp: none !important;
  -webkit-line-clamp: unset !important;
  max-height: none !important;
}
]]

local CSS_OUTPUTS = [[
.sf-clamp {
  line-clamp: none !important;
  -webkit-line-clamp: unset !important;
  max-height: none !important;
}
]]

local CSS_WORK = [[
.sf-work-row .md > p, .sf-work-line .md > p {
  line-clamp: none !important;
  -webkit-line-clamp: unset !important;
}
]]

local CSS_BY_AREA = {
	thoughts = CSS_THOUGHTS,
	tools = CSS_TOOLS,
	outputs = CSS_OUTPUTS,
	work = CSS_WORK,
}

local function config_path()
	local home = tern.getenv("HOME")
	if home == nil or home == "" then
		return nil
	end
	return home .. "/.config/tern/unfold-all.lua"
end

local function load_cfg()
	local cfg = { thoughts = true, tools = true, outputs = true, work = true }
	local path = config_path()
	if path == nil or not tern.fs.exists(path) then
		return cfg
	end
	local ok, text = pcall(function()
		return tern.fs.read(path, 1024)
	end)
	if not ok or type(text) ~= "string" then
		return cfg
	end
	for key, val in text:gmatch("(%a+)%s*=%s*(%a+)") do
		if CSS_BY_AREA[key] ~= nil and val == "false" then
			cfg[key] = false
		end
	end
	return cfg
end

local function apply(cx)
	local cfg = load_cfg()
	local parts = {}
	for _, area in ipairs(AREAS) do
		if cfg[area] then
			table.insert(parts, CSS_BY_AREA[area])
		end
	end
	cx.css("unfold-all", table.concat(parts, "\n"))
end

tern.on("window_start", apply)
-- Reload does not re-fire window_start; apply in this window VM too.
tern.timer(50, apply)
