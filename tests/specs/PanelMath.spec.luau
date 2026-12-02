--!strict
local expect = require("../lib/expect")
local PanelMath = require("../../src/Client/Hud/PanelMath")

local tests = {}

-- 801x413 touch: panel 208 to 720, y 24 to 330; jump button 706 to 776, y 265 to 335.
tests["a panel is cut back off the jump button"] = function()
	local s = PanelMath.fit(208, 720, 24, 330, { { x = 706, y = 265, w = 70, h = 70 } }, 10, 300)
	expect.eq(s.left, 208, "left kept")
	expect.eq(s.right, 696, "right edge clear of the jump button by the margin")
	expect.eq(s.center, 452, "centre follows")
end

tests["a jump button below the panel does not matter"] = function()
	local s = PanelMath.fit(208, 720, 24, 250, { { x = 706, y = 265, w = 70, h = 70 } }, 10, 300)
	expect.eq(s.right, 720, "unchanged")
end

tests["a thumbstick on the left raises the left edge"] = function()
	local s = PanelMath.fit(150, 600, 24, 330, { { x = 20, y = 200, w = 160, h = 160 } }, 10, 300)
	expect.eq(s.left, 190, "left past the thumbstick")
	expect.eq(s.right, 600, "right kept")
end

tests["no blockers keeps the base span"] = function()
	local s = PanelMath.fit(100, 500, 0, 300, {}, 10, 300)
	expect.eq(s.width, 400, "width")
end

tests["a blocker beside the panel is ignored"] = function()
	local s = PanelMath.fit(100, 500, 0, 300, { { x = 600, y = 100, w = 70, h = 70 } }, 10, 300)
	expect.eq(s.right, 500, "unchanged")
end

tests["the width never drops below the floor"] = function()
	local s = PanelMath.fit(100, 500, 0, 300, { { x = 250, y = 100, w = 70, h = 70 } }, 10, 300)
	expect.truthy(s.width >= 300, "floor kept")
end

return tests
