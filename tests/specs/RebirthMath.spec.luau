--!strict
local expect = require("../lib/expect")
local RebirthMath = require("../../src/Client/Hud/RebirthMath")

local tests = {}

tests["multiplier text drops a trailing zero and never rounds up"] = function()
	expect.eq(RebirthMath.multiplierText(1), "x1", "one")
	expect.eq(RebirthMath.multiplierText(1.5), "x1.5", "one and a half")
	expect.eq(RebirthMath.multiplierText(2), "x2", "two")
	expect.eq(RebirthMath.multiplierText(2.5), "x2.5", "two and a half")
	expect.eq(RebirthMath.multiplierText(2.999), "x2.99", "floored")
end

tests["the button shows only when the server says canRebirth"] = function()
	expect.eq(RebirthMath.visible({ canRebirth = true }), true, "true")
	expect.eq(RebirthMath.visible({ canRebirth = false }), false, "false")
	expect.eq(RebirthMath.visible({}), false, "missing")
	expect.eq(RebirthMath.visible(nil), false, "no state")
end

tests["glow line reads current and next from the state"] = function()
	local a, b = RebirthMath.glowLine({ rebirths = 0, nextRebirthMultiplier = 1.5 }, 0.5)
	expect.eq(a, "x1", "first current")
	expect.eq(b, "x1.5", "first next")
	local c, d = RebirthMath.glowLine({ rebirths = 2, nextRebirthMultiplier = 2.5 }, 0.5)
	expect.eq(c, "x2", "third current")
	expect.eq(d, "x2.5", "third next")
	local _, e = RebirthMath.glowLine({ rebirths = 1 }, 0.5)
	expect.eq(e, "x2", "fallback next")
end

return tests
