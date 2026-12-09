-- Quake console (MIT, same license as the rest of hyprluggage).
-- A special workspace that drops over the current one. One tiled window, or
-- none, is a centered panel: half the usable height and twice as wide as it
-- is tall. A second tiled window keeps that height and takes the full width.
-- Floating windows are not part of the count. The size is the gaps around the
-- workspace, recomputed from the monitor the console is open on (or the
-- focused monitor while it is hidden), so a scale change or another output
-- resizes it. Written from that behavior only.
--
-- Keys are bound in tiling.lua. This file's pure core has no side effects;
-- the live wiring below runs only when the compositor API is present.

local M = {}

-- toggle_special takes the short name. Moves use the special: name.
M.ID = "qconsole"
M.NAME = "special:qconsole"

-- Fraction of the usable height the console keeps, measured from the top.
M.SHARE = 0.5
-- Single-window panel width, as a multiple of its height.
M.BOX = 2

-- reserved is either { left, top, right, bottom } or a left/top/right/bottom array.
function M.insets(reserved)
	if type(reserved) ~= "table" then
		return 0, 0, 0, 0
	end
	if reserved.left or reserved.top or reserved.right or reserved.bottom then
		return tonumber(reserved.left) or 0, tonumber(reserved.top) or 0,
			tonumber(reserved.right) or 0, tonumber(reserved.bottom) or 0
	end
	return tonumber(reserved[1]) or 0, tonumber(reserved[2]) or 0,
		tonumber(reserved[3]) or 0, tonumber(reserved[4]) or 0
end

-- Gaps that place the console. mon is { width, height, scale, transform, reserved }
-- in the compositor's monitor shape: width and height are the panel's physical
-- pixels (quarter-turns have not been applied yet), reserved is already logical.
-- tiled is the number of tiled windows on the console.
-- Returns top, right, bottom, left, or nil when the monitor cannot be measured.
function M.gaps(mon, tiled)
	-- The live monitor handle is userdata, not a table. Field access works
	-- either way; the type check has to allow both.
	if (type(mon) ~= "table" and type(mon) ~= "userdata")
		or not mon.scale or mon.scale <= 0 or not mon.width or not mon.height then
		return nil
	end

	local width, height = tonumber(mon.width), tonumber(mon.height)
	local scale = tonumber(mon.scale)
	if not width or not height or not scale or scale <= 0 then
		return nil
	end
	local transform = tonumber(mon.transform) or 0
	if transform % 2 == 1 then
		width, height = height, width
	end

	local left, top, right, bottom = M.insets(mon.reserved)
	local area_w = math.floor(width / scale + 0.5) - left - right
	local area_h = math.floor(height / scale + 0.5) - top - bottom
	if area_w < 1 or area_h < 1 then
		return nil
	end

	local tall = math.floor(area_h * M.SHARE)
	if tall < 1 then
		tall = 1
	end
	local wide = area_w
	if (tiled or 0) <= 1 then
		local boxed = tall * M.BOX
		if boxed < wide then
			wide = boxed
		end
	end

	return 0, math.floor((area_w - wide) / 2), math.floor(area_h - tall), math.floor((area_w - wide) / 2)
end

-- Live wiring. Absent under the unit test, which only requires the pure core.
if type(hl) == "table" then
	local side, under

	local function apply(mon, tiled)
		local top, right, bottom, left = M.gaps(mon, tiled)
		if not right then
			return false
		end
		if side == right and under == bottom then
			return false
		end
		side, under = right, bottom
		hl.workspace_rule({
			workspace = M.NAME,
			gaps_in = 0,
			gaps_out = { top = top, right = right, bottom = bottom, left = left },
		})
		return true
	end

	local function tiled_count()
		local ok, windows = pcall(hl.get_workspace_windows, M.NAME)
		if not ok or type(windows) ~= "table" then
			return 0
		end
		local n = 0
		for _, window in ipairs(windows) do
			if window and not window.floating then
				n = n + 1
			end
		end
		return n
	end

	-- Prefer the output the console is already showing on. A focus hop to
	-- another screen must not resize a console that is open elsewhere. While
	-- it is hidden, size for the output that will show it next.
	local function console_monitor()
		local ok, ws = pcall(hl.get_workspace, M.NAME)
		local mon = ok and ws and ws.visible and ws.monitor
		if mon and mon.scale and mon.scale > 0 then
			return mon
		end
		return hl.get_active_monitor()
	end

	local function refit(monitor)
		if apply(monitor or console_monitor(), tiled_count()) then
			hl.exec_scheduled_prop_refresh_immediately()
		end
	end

	local function refit_if(ws, mon)
		if ws and ws.name == M.NAME then
			refit(mon)
		end
	end

	-- Hidden consoles are sized on the way in. Counting windows while it is
	-- hidden would rewrite the rule for every window opened anywhere else.
	local function recount()
		local ok, ws = pcall(hl.get_workspace, M.NAME)
		if ok and ws and ws.visible then
			refit()
		end
	end

	refit()

	hl.on("monitor.layout_changed", function()
		refit()
	end)
	hl.on("monitor.focused", function()
		refit()
	end)
	hl.on("workspace.special_active", refit_if)
	hl.on("workspace.move_to_monitor", refit_if)
	-- window.close still counts the window on the way out; destroy follows it.
	hl.on("window.open", recount)
	hl.on("window.destroy", recount)
	hl.on("window.move_to_workspace", recount)
	hl.on("window.update_rules", recount)
end

return M
