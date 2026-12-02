--!strict
local expect = require("../lib/expect")
local LabelMath = require("../../src/Client/Hud/LabelMath")

local tests = {}

tests["only the nearest few within range are shown"] = function()
	local show = LabelMath.visible({ 10, 5, 40, 8, 20 }, 2, 30)
	expect.eq(show[2], true, "nearest")
	expect.eq(show[4], true, "second nearest")
	expect.eq(show[1], false, "third is cut")
	expect.eq(show[3], false, "out of range")
	expect.eq(show[5], false, "cut")
end

tests["thirty critters show at most the cap"] = function()
	local d: { number } = {}
	for i = 1, 30 do
		d[i] = 5 + i * 0.5
	end
	local n = 0
	for _, v in LabelMath.visible(d, LabelMath.MAX_SHOWN, LabelMath.MAX_DISTANCE) do
		if v then
			n += 1
		end
	end
	expect.eq(n, LabelMath.MAX_SHOWN, "capped")
end

tests["ties go to the lower index and few critters all show"] = function()
	local show = LabelMath.visible({ 7, 7, 7 }, 2, 30)
	expect.eq(show[1], true, "first")
	expect.eq(show[2], true, "second")
	expect.eq(show[3], false, "third")
	local all = LabelMath.visible({ 3, 4 }, 6, 30)
	expect.eq(all[1] and all[2], true, "both")
	expect.eq(#LabelMath.visible({}, 6, 30), 0, "none")
end

tests["rich text colours only the tier line"] = function()
	expect.eq(
		LabelMath.richText("Puddle Newt\nCommon", "E3E7F0"),
		'Puddle Newt\n<font color="#E3E7F0">Common</font>',
		"tier"
	)
	expect.eq(LabelMath.richText("Solo", "E3E7F0"), "Solo", "no break")
	expect.eq(LabelMath.tierOf("Gold Newt\nRare · ×1.5"), "Rare", "tier word")
	expect.eq(LabelMath.tierOf("Solo"), nil, "none")
end

return tests
