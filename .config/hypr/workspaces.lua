-- Occupied-workspace navigation (MIT, same license as the rest of hyprluggage).
-- Written from the behavior description only (previous/next occupied workspace
-- on the focused monitor, empty gaps skipped, a new workspace after the last
-- one up to MAX_WORKSPACE, no wrapping), not from any other implementation.
--
-- Keys are bound in tiling.lua via require("workspaces").go_prev etc.
-- This file has no side effects, so require() is safe from any load order and
-- from the generated VNC twins.

local M = {}

-- Highest workspace id this module will switch to or create. Matches Super+0
-- (workspace 10) and the Waybar labels 1-10. Existing workspaces above this
-- (for example one opened with hyprctl) stay reachable only by Previous, which
-- walks back toward 1-10; Next never goes higher and never creates above this.
M.MAX_WORKSPACE = 10

-- Pure core (unit-tested in install/tests/workspaces-test.lua).
--   list     array of { id = <int>, monitor = <monitor id>, windows = <int>, special = <bool> }
--   monitor  id of the focused monitor
--   current  numeric id of the workspace that is active on that monitor
--   dir      1 = next, -1 = previous
--   moving   true when a window is going along (see the last rule)
-- Returns the target workspace id, or nil for "stay where you are".
function M.target(list, monitor, current, dir, moving)
	local occupied = {}     -- ids with windows on this monitor
	local taken = {}        -- ids a "new" workspace must not reuse
	local current_windows = 0

	for _, ws in ipairs(list) do
		if ws.id and ws.id > 0 and not ws.special then
			local mine = ws.monitor == monitor
			if ws.id == current and mine then
				current_windows = ws.windows
			end
			if mine and ws.windows > 0 then
				occupied[#occupied + 1] = ws.id
			end
			if ws.windows > 0 or not mine then
				taken[ws.id] = true
			end
		end
	end

	local best
	for _, id in ipairs(occupied) do
		-- Next never lands on an id above the cap, even if it already exists.
		-- Previous has no cap, so a workspace opened above 10 can walk back down.
		if dir > 0 and id > current and id <= M.MAX_WORKSPACE and (not best or id < best) then
			best = id
		elseif dir < 0 and id < current and (not best or id > best) then
			best = id
		end
	end
	if best then
		return best
	end

	-- Nothing occupied in that direction (within the cap, for Next).
	if dir < 0 then
		return nil -- no wrapping
	end
	if current_windows == 0 then
		return nil -- already on the empty workspace at the end
	end
	if moving and current_windows == 1 then
		return nil -- the window is alone here; moving it to a new workspace gains nothing
	end

	-- New workspace: first free id after current, skipping ids in use on any
	-- monitor. Never above the cap; if none is free, do nothing.
	local new = current + 1
	while taken[new] do
		new = new + 1
	end
	if new > M.MAX_WORKSPACE then
		return nil
	end
	return new
end

-- Snapshot of the live compositor state for M.target.
local function snapshot()
	local mon = hl.get_active_monitor()
	if not mon then
		return nil
	end
	local active = mon.active_workspace
	if not active or not active.id then
		return nil -- named workspace: not part of the numbered sequence
	end
	local list = {}
	for _, ws in ipairs(hl.get_workspaces()) do
		local wm = ws.monitor
		list[#list + 1] = { id = ws.id, monitor = wm and wm.id, windows = ws.windows, special = ws.special }
	end
	return list, mon.id, active.id
end

local function go(dir)
	local list, monitor, current = snapshot()
	if not list then
		return
	end
	local target = M.target(list, monitor, current, dir, false)
	if target then
		return hl.dispatch(hl.dsp.focus({ workspace = target }))
	end
end

local function move(dir)
	if not hl.get_active_window() then
		return
	end
	local list, monitor, current = snapshot()
	if not list then
		return
	end
	local target = M.target(list, monitor, current, dir, true)
	if target then
		return hl.dispatch(hl.dsp.window.move({ workspace = target, follow = true }))
	end
end

function M.go_prev() return go(-1) end
function M.go_next() return go(1) end
function M.move_prev() return move(-1) end
function M.move_next() return move(1) end

return M
