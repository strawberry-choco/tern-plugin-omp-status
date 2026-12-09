--!strict
-- omp-status, window half: status dots on tab rows, in the vertical
-- sidebar and the horizontal tab bar alike.
--
--   accent  running            warn  waiting for you (blocked)
--   ok      finished            bad  failed
--
-- Tern tracks every agent and terminal pane. Running, waiting and bell reach
-- the tab icon as data-st, so those dots are plain CSS over [data-pane][data-st]
-- and restyle the moment Tern repaints the icon. A finished or failed turn or
-- command is a tab alert the icon does not carry, so that mark is a rule for
-- the pane's row: agent_finished / command_finished adds it when work ended
-- unseen, and focusing the tab (or the next turn/command starting) drops it.
-- An unseen agent finish always toasts; an unseen terminal command toasts only
-- once it ran at least TERMINAL_TOAST_MS so quick commands stay quiet.
--
-- Unseen results live in tern.kv, which every window half of this plugin
-- shares, so a reload does not relight them. No polling, and no
-- cx.agents:list() (its synchronous call has stalled window hooks in
-- production before): everything is event-driven.
--
-- chrome.tab_title is not used: it never reaches the vertical sidebar.

-- Minimum duration (ms) for an unseen terminal command to also fire a toast.
local TERMINAL_TOAST_MS = 3000

local function is_tracked(kind: PaneKind?): boolean
	return kind == "agent" or kind == "terminal"
end

-- Pane -> how its unseen turn ended ("res": "done" | "failed"); nil while
-- there is nothing to show.
local function res_key(pane: number): string
	return "res:" .. tostring(pane)
end

local function pending(pane: number): string?
	return tern.kv.get(res_key(pane))
end

local function set_pending(pane: number, result: string?)
	tern.kv.set(res_key(pane), result)
end

-- The sheet installed last, so unchanged rebuilds restyle nothing.
local installed: string? = nil

-- Tern's own data-st indicator, reshaped into a 7 px dot at the icon's
-- right edge, above a manual tab color and clear of split stacking.
-- Proven geometry; only the per-state colors are ours.
-- Suppress ::before too: position:static on .tn-dk/.tn-dk-c would otherwise
-- let Tern's working tile gloss (inset:0) escape onto the entire tab row.
-- Tern makes waiting a rotated square and failed a border-built triangle,
-- and rings bell: reset border, radius, transform and shadow here or those
-- shapes leak through the dot's box (a failed mark reads as a rectangle).
local BASE = [[
:is(#sidebar,#tabbar) .tn-dk {position:static;display:flex;align-items:center;gap:2px;width:auto;height:16px;z-index:1;}
:is(#sidebar,#tabbar) .tn-dk-c {position:static;display:grid;width:13px;height:13px;transform:none;filter:none;animation:none;z-index:auto;}
:is(#sidebar,#tabbar) .tn-dk-c .tn-dk-g {position:static;width:100%;height:100%;}
#sidebar .nav-row {padding-right:24px;}
#tabbar .tt {padding-right:24px;}
:is(#sidebar,#tabbar) .tn-tc {position:absolute;right:10px;top:50%;margin-top:-3.5px;z-index:0;}
#tabbar .tt .fc {display:none;}
:is(#sidebar,#tabbar) .tn-dk-c[data-st]::after {display:none;right:10px;top:50%;bottom:auto;margin-top:-3.5px;width:7px;height:7px;border:0;border-radius:50%;transform:none;box-shadow:none;animation:none;opacity:1;}
:is(#sidebar,#tabbar) .tn-dk-c[data-st]::before {display:none;}
]]

local function rebuild(cx: WindowCx)
	local rules: { string } = { BASE }
	local failed_rows: { string } = {}
	for _, pane in cx.session:panes() do
		if is_tracked(pane.kind) then
			local id = pane.pane
			local sel = string.format(':is(#sidebar,#tabbar) .tn-dk-c[data-pane="%d"]', id)
			-- Live states, straight off the icon Tern repaints. Fixed
			-- colors, legible in light and dark themes alike.
			table.insert(rules, sel .. "[data-st='working']::after{display:block;background:#4c9eff;z-index:1;}")
			table.insert(rules, sel .. "[data-st='waiting']::after{display:block;background:#e3c04b;z-index:3;}")
			-- Bells, and any finish a future Tern does put on the icon,
			-- ride the icon the same way.
			table.insert(rules, sel .. "[data-st='done']::after," .. sel .. "[data-st='bell']::after{display:block;background:#4cbb70;z-index:2;}")
			table.insert(rules, sel .. "[data-st='failed']::after{display:block;background:#ef6b73;z-index:4;}")
			-- The finish mark: the icon carries no data-st for a finished
			-- agent turn, so paint the pane's row while an unseen result is
			-- pending, colored by how the turn ended. Tern's sheet rounds the
			-- icon's ::after but nothing styles a row's, so this rule needs
			-- its own border-radius or the mark reads as a square.
			local result = pending(id)
			if result ~= nil then
				local failed = result == "failed"
				local rule = string.format(
					':is(#sidebar .nav-row, #tabbar .tt):has(.tn-dk-c[data-pane="%d"])::after'
						.. '{content:"";position:absolute;right:10px;top:50%%;margin-top:-3.5px;'
						.. "width:7px;height:7px;border-radius:50%%;background:%s;z-index:%d;}",
					id,
					if failed then "#ef6b73" else "#4cbb70",
					if failed then 4 else 2
				)
				-- Emit failed row rules last so red wins over green in split tabs.
				table.insert(if failed then failed_rows else rules, rule)
			end
		end
	end
	for _, rule in failed_rows do
		table.insert(rules, rule)
	end
	local css = table.concat(rules, "\n")
	if css ~= installed then
		installed = css
		tern.css("dots", css)
	end
end

-- The entry runs before any event can reach us, and a reload re-runs the
-- entry without window_start, so learn once from a timer's fresh cx.
tern.timer(0, function(cx: WindowCx?)
	if cx ~= nil then
		rebuild(cx)
	end
end)

tern.on("window_start", function(cx: WindowCx)
	rebuild(cx)
end)

-- Agent panes appear and leave: follow the rules.
tern.on("pane_created", function(_ev: PaneEvent, cx: WindowCx)
	rebuild(cx)
end)

tern.on("pane_closed", function(ev: PaneEvent, cx: WindowCx)
	set_pending(ev.pane, nil)
	rebuild(cx)
end)

tern.on("tab_created", function(_ev: TabEvent, cx: WindowCx)
	rebuild(cx)
end)

tern.on("tab_closed", function(_ev: TabEvent, cx: WindowCx)
	rebuild(cx)
end)

-- Shells typed into, directories and titles: these cover panes arriving
-- from the daemon, which fire no pane_created, and an omp session started
-- at a prompt, whose kind turns agent as its surface opens.
tern.on("title", function(_ev: TitleEvent, cx: WindowCx)
	rebuild(cx)
end)

tern.on("cwd", function(_ev: CwdEvent, cx: WindowCx)
	rebuild(cx)
end)

tern.on("command_started", function(ev: CommandStartedEvent, cx: WindowCx)
	local info = cx.session:pane(ev.pane)
	if info ~= nil and info.kind == "terminal" then
		set_pending(ev.pane, nil)
	end
	rebuild(cx)
end)

tern.on("command_finished", function(ev: CommandFinishedEvent, cx: WindowCx)
	local info = cx.session:pane(ev.pane)
	if info ~= nil and info.kind == "terminal" then
		local focused = cx.session:focused()
		local seen = focused ~= nil
			and cx.session:tab_of(focused) == cx.session:tab_of(ev.pane)
		if seen then
			set_pending(ev.pane, nil) -- watched live: no mark, no toast
		else
			local ok = ev.status == 0
			set_pending(ev.pane, if ok then "done" else "failed")
			if ev.took_ms >= TERMINAL_TOAST_MS then
				local title = if info.title ~= "" then info.title else "Terminal"
				cx:toast(
					if ok then "success" else "error",
					title,
					if ok then "Command finished" else "Command failed"
				)
			end
		end
	end
	rebuild(cx)
end)

tern.on("session_ended", function(_ev: SessionEndedEvent, cx: WindowCx)
	rebuild(cx)
end)

-- A new turn makes the next finish news again.
tern.on("agent_state", function(ev: AgentStateEvent, cx: WindowCx)
	if ev.new == "working" then
		set_pending(ev.pane, nil)
	end
	rebuild(cx)
end)

tern.on("agent_finished", function(ev: AgentFinishedEvent, cx: WindowCx)
	if ev.result == "done" or ev.result == "failed" then
		local focused = cx.session:focused()
		local seen = focused ~= nil
			and cx.session:tab_of(focused) == cx.session:tab_of(ev.pane)
		if seen then
			set_pending(ev.pane, nil) -- watched live: no mark, no toast
		else
			set_pending(ev.pane, ev.result)
			local info = cx.session:pane(ev.pane)
			local title = if info ~= nil and info.title ~= "" then info.title else "Agent"
			cx:toast(
				if ev.result == "done" then "success" else "error",
				title,
				if ev.result == "done" then "Turn finished" else "Turn failed"
			)
		end
	else -- exited or closed: the agent is gone
		set_pending(ev.pane, nil)
	end
	rebuild(cx)
end)

-- Visiting a tab retires its unseen finish marks.
tern.on("focus", function(ev: FocusEvent, cx: WindowCx)
	local cleared = false
	for _, pane in cx.session:panes() do
		if is_tracked(pane.kind) and pane.tab == ev.tab and pending(pane.pane) ~= nil then
			set_pending(pane.pane, nil)
			cleared = true
		end
	end
	if cleared then
		rebuild(cx)
	end
end)
