--!strict
local expect = require("../lib/expect")
local StealMath = require("../../src/Client/Hud/StealMath")

local tests = {}

tests["hold progress runs 0 to 1 and clamps"] = function()
	expect.eq(StealMath.progress(nil, 1.5), 0, "not holding")
	expect.eq(StealMath.progress(0, 1.5), 0, "start")
	expect.near(StealMath.progress(0.75, 1.5), 0.5, 1e-9, "half")
	expect.eq(StealMath.progress(9, 1.5), 1, "clamped")
	expect.eq(StealMath.progress(-1, 1.5), 0, "negative")
	expect.eq(StealMath.progress(0.1, 0), 1, "a tap prompt is full")
end

tests["the nearest shown prompt wins"] = function()
	expect.eq(StealMath.nearest({}), nil, "none shown")
	expect.eq(StealMath.nearest({ { distance = 7 }, { distance = 3 }, { distance = 5 } }), 2, "closest")
	expect.eq(StealMath.nearest({ { distance = 4 }, { distance = 4 } }), 1, "tie goes to the first")
end

tests["remaining time rounds up to a tenth"] = function()
	expect.eq(StealMath.remaining(nil, 1.5), nil, "idle")
	expect.near(StealMath.remaining(0.55, 1.5) :: number, 1.0, 1e-9, "1.0")
	expect.eq(StealMath.remaining(5, 1.5), 0, "never negative")
end

return tests
