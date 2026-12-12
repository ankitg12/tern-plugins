--!strict
-- Unfold all: force-expand everything Tern would fold so the user sees
-- whatever is going to the LLM (thoughts, tool calls + results, clamps).
--
-- Config (all on by default; set any to false to opt out):
--   ~/.config/tern/unfold-all.lua
--     return { thoughts = true, tools = true, outputs = true, work = true, future = true }
-- Parsed line-wise (`key = false`); missing file or keys mean "unfold".
-- NOTE: injected via cx.css, which reaches window surfaces only. The web
-- tab runs no window entry, so it keeps Tern's native folding.

local AREAS = { "thoughts", "tools", "outputs", "work", "future" }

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

-- Catches folding Tern adds in later versions: substring-match on the state
-- words Tern already uses (folded/collapsed/clamp), scoped to transcript
-- surfaces so app chrome (sidebars, panels) is untouched. `display: revert`
-- drops Tern's `display: none` back to the element's natural display.
-- When the audit helper names a new class, graduate it into a section above.
local CSS_FUTURE = [[
.sf-rail [class*="folded"], .sf-main [class*="folded"],
.sf-rail [class*="collapsed"], .sf-main [class*="collapsed"] {
  display: revert !important;
  max-height: none !important;
}
.sf-rail [class*="clamp"], .sf-main [class*="clamp"] {
  line-clamp: none !important;
  -webkit-line-clamp: unset !important;
  max-height: none !important;
}
]]

local CSS_BY_AREA = {
	thoughts = CSS_THOUGHTS,
	tools = CSS_TOOLS,
	outputs = CSS_OUTPUTS,
	work = CSS_WORK,
	future = CSS_FUTURE,
}

local function config_path()
	local home = tern.getenv("HOME")
	if home == nil or home == "" then
		return nil
	end
	return home .. "/.config/tern/unfold-all.lua"
end

local function load_cfg()
	local cfg = { thoughts = true, tools = true, outputs = true, work = true, future = true }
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

-- Timer callbacks receive no cx; only window_start supplies a live WindowCx.
-- Capture it for the reload path (reload does not re-fire window_start).
local live_cx = nil
local painted = false
local attempts = 0

local function safe_apply(cx)
	if cx == nil or painted or attempts >= 20 then
		return
	end
	attempts = attempts + 1
	painted = true
	local ok, err = pcall(apply, cx)
	if not ok then
		painted = false
		tern.log.warn("unfold-all failed", err)
	end
end

tern.on("window_start", function(cx)
	live_cx = cx
	painted = false
	safe_apply(cx)
end)
tern.timer(50, function()
	safe_apply(live_cx)
end)
