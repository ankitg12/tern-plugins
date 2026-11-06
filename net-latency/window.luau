--!strict
-- Net Latency — gateway + internet RTT as a Tern status segment.
-- Shows "gw 4ms / net 13ms". Red tone when either leg is slow or down.
--
-- Two pings, sequential, light budget: one packet each, 2s timeout each.
-- Gateway (default route) separates local WiFi fault from ISP fault.
-- 1.1.1.1 separates ISP fault from LLM-endpoint fault.
-- Refresh 10s. Formatter does zero work: returns the prebuilt segment.

local gw_ms: string? = nil -- "4" or nil when down
local net_ms: string? = nil -- "13" or nil when down
local cached_segments: { any }? = nil

local NET_HOST = "1.1.1.1"

-- Parse "time=13.267 ms" out of macOS/Linux ping stdout.
local function parse_ms(stdout: string): string?
	local ms = string.match(stdout, "time=(%d+%.?%d*)%s*ms")
	if ms then
		return string.format("%d", tonumber(ms))
	end
	return nil
end

-- Tone: red when down or slow (gw > 50ms, net > 150ms), ok otherwise.
local function tone(): string
	local gw = if gw_ms then tonumber(gw_ms) else nil
	local net = if net_ms then tonumber(net_ms) else nil
	if gw == nil or net == nil then
		return "error"
	end
	if gw > 50 or net > 150 then
		return "error"
	end
	return "ok"
end

local function rebuild()
	local segments: { any } = {}
	local text: string
	if gw_ms == nil and net_ms == nil then
		text = "net off"
	elseif gw_ms == nil then
		text = "gw off / net " .. (net_ms :: string) .. "ms"
	elseif net_ms == nil then
		text = "gw " .. (gw_ms :: string) .. "ms / net off"
	else
		text = "gw " .. (gw_ms :: string) .. "ms / net " .. (net_ms :: string) .. "ms"
	end
	table.insert(segments, { icon = "broadcast", text = text, tone = tone() })
	cached_segments = segments
end

local function poll_net()
	-- Step 1: gateway = first hop of default route (macOS + Linux).
	tern.process.run({ "sh", "-c", "route -n get default 2>/dev/null | awk '/gateway:/{print $2}' || ip route show default 2>/dev/null | awk '{print $3}' | head -1" }, { timeout_ms = 3000 }, function(gw_result, _cx)
		local gw = nil
		if gw_result.status == 0 then
			gw = (string.gsub(gw_result.stdout, "^%s*(.-)%s*$", "%1"))
			if gw == "" then
				gw = nil
			end
		end
		if gw == nil then
			gw_ms = nil
			net_ms = nil
			rebuild()
			tern.chrome.refresh()
			tern.timer(10000, poll_net)
			return
		end
		-- Step 2: ping gateway, then internet host.
		tern.process.run({ "ping", "-c", "1", "-t", "2", gw }, { timeout_ms = 4000 }, function(gw_ping, _cx2)
			gw_ms = if gw_ping.status == 0 then parse_ms(gw_ping.stdout) else nil
			tern.process.run({ "ping", "-c", "1", "-t", "2", NET_HOST }, { timeout_ms = 4000 }, function(net_ping, _cx3)
				net_ms = if net_ping.status == 0 then parse_ms(net_ping.stdout) else nil
				rebuild()
				tern.chrome.refresh()
				tern.timer(10000, poll_net)
			end)
		end)
	end)
end

tern.chrome.status(function(_pane)
	return cached_segments
end)

rebuild()
poll_net()
