--!strict
-- Zero-LLM click-to-speak / Stop button in Tern's status bar using ~/tools/speak.

local speaking = false
local gen = 0

local function pidfile(): string
	return tern.plugin.data .. "/speak.pid"
end

local function set_speaking(next_state: boolean)
	speaking = next_state
	tern.chrome.refresh()
end

local function stop_speak()
	gen += 1
	set_speaking(false)
	tern.process.run({ "bash", "./speak-selection.sh", "stop", pidfile() }, {}, function() end)
end

local function start_speak(cx: any)
	gen += 1
	local my_gen = gen
	set_speaking(true)
	tern.process.run({ "bash", "./speak-selection.sh", "start", pidfile() }, {}, function(result, cb_cx)
		if gen ~= my_gen then
			return
		end
		set_speaking(false)
		local target_cx = cb_cx or cx
		if result.status == 42 and target_cx then
			target_cx:toast("info", "Speak Bar", "Highlight or copy text first, then click Speak.")
		elseif result.status ~= 0 and result.status ~= -1 and result.status ~= 143 and target_cx then
			local err = (result.stderr or ""):gsub("%s+$", "")
			if err == "" then
				err = "exit " .. tostring(result.status)
			end
			target_cx:toast("error", "Speak Bar", err)
		end
	end)
end

tern.command({
	id = "toggle",
	title = "Speak selection / Stop speaking",
	keys = { "ctrl+alt+s" },
	run = function(cx)
		if speaking then
			stop_speak()
		else
			start_speak(cx)
		end
	end,
})

tern.command({
	id = "stop",
	title = "Stop speaking",
	available = function()
		return speaking
	end,
	run = function()
		stop_speak()
	end,
})

tern.chrome.widget("speak", {
	name = "Speak",
	description = "Click to speak highlighted or copied text via ~/tools/speak, click again to stop",
	styles = { "text" },
	render = function(_pane)
		if speaking then
			return {
				text = "■ Stop",
				tone = "error",
				title = "Stop speaking (Ctrl+Alt+S)",
				command = "plugin.speak-bar.toggle",
			}
		end
		return {
			text = "▶ Speak",
			tone = "accent",
			title = "Speak selected or copied text (Ctrl+Alt+S)",
			command = "plugin.speak-bar.toggle",
		}
	end,
})
