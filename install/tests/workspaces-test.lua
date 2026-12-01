-- Unit tests for the pure core of .config/hypr/workspaces.lua.
-- Run from the repo root: lua5.4 install/tests/workspaces-test.lua
package.path = "./.config/hypr/?.lua;" .. package.path
local ws = require("workspaces")

local failures = 0
local function eq(name, got, want)
	if got ~= want then
		failures = failures + 1
		io.stderr:write(string.format("FAIL %s: got %s, want %s\n", name, tostring(got), tostring(want)))
	end
end

local function L(...) -- L({id, monitor, windows}, ...)
	local out = {}
	for _, t in ipairs({ ... }) do
		out[#out + 1] = { id = t[1], monitor = t[2], windows = t[3], special = t[4] or false }
	end
	return out
end

eq("MAX_WORKSPACE is 10", ws.MAX_WORKSPACE, 10)

-- Occupied: 1, 3, 7 on monitor 0; cursor on 3. Gap-skipping below the cap.
local base = L({ 1, 0, 2 }, { 3, 0, 1 }, { 7, 0, 4 })
eq("next skips gap", ws.target(base, 0, 3, 1), 7)
eq("prev skips gap", ws.target(base, 0, 3, -1), 1)
eq("next from 1", ws.target(base, 0, 1, 1), 3)
eq("prev at start: no wrap", ws.target(base, 0, 1, -1), nil)
eq("next at end: new after last, under the cap", ws.target(base, 0, 7, 1), 8)

-- Current workspace empty (e.g. just created).
local empty_cur = L({ 1, 0, 2 }, { 3, 0, 1 }, { 5, 0, 0 })
eq("empty current, prev goes to occupied", ws.target(empty_cur, 0, 5, -1), 3)
eq("empty current at end: stay", ws.target(empty_cur, 0, 5, 1), nil)
eq("empty current between: next", ws.target(L({ 1, 0, 1 }, { 4, 0, 0 }, { 6, 0, 1 }), 0, 4, 1), 6)

-- New workspace id must skip ids in use elsewhere.
local two_mon = L({ 1, 0, 1 }, { 2, 1, 3 }, { 3, 1, 0 }, { 4, 0, 2 })
eq("other monitor's workspaces are not mine", ws.target(two_mon, 0, 1, 1), 4)
eq("new id skips other monitor's 5", ws.target(L({ 4, 0, 1 }, { 5, 1, 1 }, { 6, 1, 0 }), 0, 4, 1), 7)
eq("prev ignores other monitor", ws.target(two_mon, 0, 4, -1), 1)

-- Special and named workspaces never count.
local special = L({ 1, 0, 1 }, { 2, 0, 5, true }, { 3, 0, 1 })
eq("special skipped", ws.target(special, 0, 1, 1), 3)
eq("named (nil id) skipped", ws.target({ { id = nil, monitor = 0, windows = 3, special = false }, { id = 1, monitor = 0, windows = 1, special = false } }, 0, 1, 1), 2)

-- Moving the only window of a workspace past the end is a no-op; otherwise a new one is made.
eq("move alone to new: stay", ws.target(L({ 1, 0, 1 }), 0, 1, 1, true), nil)
eq("move from shared to new", ws.target(L({ 1, 0, 2 }), 0, 1, 1, true), 2)
eq("switch alone to new is allowed", ws.target(L({ 1, 0, 1 }), 0, 1, 1, false), 2)
eq("move prev still skips gaps", ws.target(base, 0, 7, -1, true), 3)

-- Empty list / lone empty workspace.
eq("only an empty workspace", ws.target(L({ 1, 0, 0 }), 0, 1, 1), nil)
eq("only an empty workspace, prev", ws.target(L({ 1, 0, 0 }), 0, 1, -1), nil)

-- Cap at MAX_WORKSPACE (10).
local at_cap = L({ 1, 0, 1 }, { 7, 0, 2 }, { 10, 0, 3 })
eq("next on 10 is a no-op", ws.target(at_cap, 0, 10, 1), nil)
eq("next on 10 still no-op with a workspace 12 already open", ws.target(L({ 1, 0, 1 }, { 10, 0, 2 }, { 12, 0, 1 }), 0, 10, 1), nil)
eq("move on 10 (shared) is a no-op", ws.target(at_cap, 0, 10, 1, true), nil)
eq("move alone on 10 is a no-op", ws.target(L({ 10, 0, 1 }), 0, 10, 1, true), nil)
eq("prev from 10 still skips gaps", ws.target(at_cap, 0, 10, -1), 7)
eq("next from 9, 10 free: new 10", ws.target(L({ 9, 0, 2 }), 0, 9, 1), 10)
eq("move from 9 (shared), 10 free: 10", ws.target(L({ 9, 0, 2 }), 0, 9, 1, true), 10)
eq("next from 9, 10 occupied: 10", ws.target(L({ 9, 0, 1 }, { 10, 0, 1 }), 0, 9, 1), 10)

-- When every id up to 10 is taken on another monitor, nothing is created.
local taken = {}
for i = 2, 10 do
	taken[#taken + 1] = { i, 1, 1 }
end
taken[#taken + 1] = { 1, 0, 2 }
eq("all ids through 10 taken elsewhere: next is a no-op", ws.target(L(table.unpack(taken)), 0, 1, 1), nil)
eq("all ids through 10 taken elsewhere: move is a no-op", ws.target(L(table.unpack(taken)), 0, 1, 1, true), nil)
eq("10 taken elsewhere, 9 free: new 9", ws.target(L({ 8, 0, 2 }, { 10, 1, 1 }), 0, 8, 1), 9)
eq("9 and 10 taken elsewhere: next from 8 is a no-op", ws.target(L({ 8, 0, 2 }, { 9, 1, 1 }, { 10, 1, 1 }), 0, 8, 1), nil)

-- Workspaces already above 10 (for example opened with hyprctl).
-- Previous walks back toward 1-10 (including via other ids above 10).
-- Next never goes higher and never creates above the cap.
local above = L({ 1, 0, 1 }, { 7, 0, 2 }, { 12, 0, 1 }, { 15, 0, 1 })
eq("prev from 12 goes toward 10", ws.target(above, 0, 12, -1), 7)
eq("prev from 15 steps through 12", ws.target(above, 0, 15, -1), 12)
eq("next from 12 does not go to 15", ws.target(above, 0, 12, 1), nil)
eq("next from 7 with 12 open does not jump to 12; creates 8 if free", ws.target(above, 0, 7, 1), 8)
-- 9 must be occupied in the list, otherwise an empty current is a no-op.
eq("next from 9 does not jump to 12; creates 10 if free", ws.target(L({ 1, 0, 1 }, { 9, 0, 2 }, { 12, 0, 1 }), 0, 9, 1), 10)
eq("next from empty 9 with 12 open is a no-op", ws.target(L({ 1, 0, 1 }, { 9, 0, 0 }, { 12, 0, 1 }), 0, 9, 1), nil)

-- Runtime wrappers with a stub `hl`.
local calls = {}
hl = {
	get_active_monitor = function()
		return { id = 0, active_workspace = { id = 3 } }
	end,
	get_workspaces = function()
		return {
			{ id = 1, monitor = { id = 0 }, windows = 2, special = false },
			{ id = 3, monitor = { id = 0 }, windows = 1, special = false },
			{ id = 7, monitor = { id = 0 }, windows = 4, special = false },
		}
	end,
	get_active_window = function() return {} end,
	dispatch = function(d) calls[#calls + 1] = d; return { ok = true } end,
	dsp = {
		focus = function(a) return "focus:" .. a.workspace end,
		window = { move = function(a) return "move:" .. a.workspace .. ":" .. tostring(a.follow) end },
	},
}
ws.go_next()
ws.go_prev()
ws.move_next()
ws.move_prev()
eq("go_next dispatch", calls[1], "focus:7")
eq("go_prev dispatch", calls[2], "focus:1")
eq("move_next dispatch", calls[3], "move:7:true")
eq("move_prev dispatch", calls[4], "move:1:true")

hl.get_active_window = function() return nil end
ws.move_next()
eq("move without a window does nothing", #calls, 4)

hl.get_active_monitor = function() return { id = 0, active_workspace = { id = nil } } end
ws.go_next()
eq("named active workspace does nothing", #calls, 4)

if failures > 0 then
	io.stderr:write(failures .. " failure(s)\n")
	os.exit(1)
end
print("workspaces-test: all passed")
