--!strict
--[[
	LabelMath (owner: ui agent): which critter name tags to draw. With a full den (30 critters) every
	tag drew at once and piled into one unreadable smear (F05-C). Only the few nearest the camera
	keep theirs. Pure: no Roblox services, so Lune tests it.
]]

local LabelMath = {}

-- F20 made critters 1.6x bigger on 6-stud pads, so tags of neighbours land a thumb apart on a phone
-- and overlap each other and the den banner. Only the one critter you stand beside keeps its tag.
LabelMath.MAX_SHOWN = 1 -- tags drawn at once
LabelMath.MAX_DISTANCE = 14 -- studs from the player; the server's own cap is 45
LabelMath.TAG_WIDTH = 210 -- pixels (the server draws 170 x 40); two lines, readable on a phone
LabelMath.TAG_HEIGHT = 56
LabelMath.TEXT_SIZE = 22 -- px per line, above Theme.MIN_TEXT
LabelMath.LIFT = 0.9 -- studs added to the server's offset so the taller pill clears the model

-- `distances[i]` is the camera distance of critter i. Returns one boolean per critter: true for the
-- `maxShown` nearest that are within `maxDistance`. Ties go to the lower index so it never flickers.
function LabelMath.visible(distances: { number }, maxShown: number, maxDistance: number): { boolean }
	local order: { number } = {}
	for i = 1, #distances do
		if distances[i] <= maxDistance then
			table.insert(order, i)
		end
	end
	table.sort(order, function(a: number, b: number): boolean
		if distances[a] ~= distances[b] then
			return distances[a] < distances[b]
		end
		return a < b
	end)
	local out: { boolean } = {}
	for i = 1, #distances do
		out[i] = false
	end
	for k = 1, math.min(maxShown, #order) do
		out[order[k]] = true
	end
	return out
end

-- Rich text for a tag: the first line (name) stays the label colour, the rest (tier word and any
-- multiplier) takes the tier colour. `tierHex` is "RRGGBB". Text without a line break is untouched.
function LabelMath.richText(text: string, tierHex: string): string
	local name, rest = string.match(text, "^([^\n]*)\n(.*)$")
	if not name then
		return text
	end
	return `{name}\n<font color="#{tierHex}">{rest}</font>`
end

-- The tier word is the first word of the second line ("Common", "Rare · ×1.5"). nil when absent.
function LabelMath.tierOf(text: string): string?
	return string.match(text, "\n(%a+)")
end

return LabelMath
