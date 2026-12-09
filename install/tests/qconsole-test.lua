-- Unit tests for the pure core of .config/hypr/qconsole.lua.
-- Run from the repo root: lua5.4 install/tests/qconsole-test.lua
package.path = "./.config/hypr/?.lua;" .. package.path
local qc = require("qconsole")

local failures = 0
local function eq(name, got, want)
	if got ~= want then
		failures = failures + 1
		io.stderr:write(string.format("FAIL %s: got %s, want %s\n", name, tostring(got), tostring(want)))
	end
end

local function gaps(name, mon, tiled, top, right, bottom, left)
	local a, b, c, d = qc.gaps(mon, tiled)
	eq(name .. " top", a, top)
	eq(name .. " right", b, right)
	eq(name .. " bottom", c, bottom)
	eq(name .. " left", d, left)
end

-- 3840x2160 at 1.6, waybar 28px on top. Logical work area 2400 x 1322.
local desk = {
	width = 3840,
	height = 2160,
	scale = 1.6,
	transform = 0,
	reserved = { left = 0, top = 28, right = 0, bottom = 0 },
}

eq("id", qc.ID, "qconsole")
eq("name", qc.NAME, "special:qconsole")

gaps("one window is a centered 2:1 panel", desk, 1, 0, 539, 661, 539)
gaps("empty console uses the same panel", desk, 0, 0, 539, 661, 539)
gaps("second tiled window takes the full width", desk, 2, 0, 0, 661, 0)
gaps("further windows stay full width", desk, 4, 0, 0, 661, 0)

-- The same reserved inset as a left/top/right/bottom array.
gaps("array reserved matches named fields", {
	width = 3840,
	height = 2160,
	scale = 1.6,
	transform = 0,
	reserved = { 0, 28, 0, 0 },
}, 1, 0, 539, 661, 539)

-- A narrow output cannot fit a 2:1 panel, so the single window spans it.
gaps("narrow output has no side gap", {
	width = 800,
	height = 1322,
	scale = 1,
	transform = 0,
	reserved = {},
}, 1, 0, 0, 661, 0)

-- Odd transforms are quarter-turns. Width and height are still the panel's
-- own pixels, so the work area is swapped before it is scaled.
gaps("quarter turn swaps the work area", {
	width = 2160,
	height = 3840,
	scale = 1,
	transform = 1,
	reserved = { left = 0, top = 0, right = 0, bottom = 0 },
}, 1, 0, 840, 1080, 840)
gaps("transform 0 does not swap", {
	width = 2160,
	height = 3840,
	scale = 1,
	transform = 0,
	reserved = { left = 0, top = 0, right = 0, bottom = 0 },
}, 1, 0, 0, 1920, 0)

-- Scale that is not an exact binary float still lands on the logical size.
gaps("scale rounds to logical pixels", {
	width = 3840,
	height = 2160,
	scale = 1.6000000238418579,
	transform = 0,
	reserved = { top = 28 },
}, 1, 0, 539, 661, 539)

eq("missing monitor", qc.gaps(nil, 1), nil)
eq("scale of zero", qc.gaps({ width = 100, height = 100, scale = 0 }, 1), nil)
eq("reserved eats the whole output", qc.gaps({
	width = 100,
	height = 100,
	scale = 1,
	reserved = { top = 100 },
}, 1), nil)

if failures > 0 then
	io.stderr:write(string.format("%d failure(s)\n", failures))
	os.exit(1)
end
print("qconsole: ok")
