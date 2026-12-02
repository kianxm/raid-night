--!strict
--[[
	RebirthMath (owner: ui agent): pure display helpers for the Rebirth button and confirm card.
	The server decides eligibility and the new multiplier; these only format what DenChanged says.
]]

local RebirthMath = {}

-- 1.5 -> "x1.5", 2 -> "x2", 2.25 -> "x2.25". Never rounds up.
function RebirthMath.multiplierText(m: number): string
	local v = math.floor(math.max(0, m) * 100 + 1e-6) / 100
	if v == math.floor(v) then
		return "x" .. tostring(math.floor(v))
	end
	local s = string.format("%.2f", v)
	s = string.gsub(s, "0+$", "")
	return "x" .. s
end

-- The button shows only when the server says so (a missing field means no).
function RebirthMath.visible(state: any): boolean
	return type(state) == "table" and state.canRebirth == true
end

-- Current and next multiplier for the "Glow x1 to x1.5" line. The current one is the saved rebirth
-- count (1 + 0.5 per rebirth); the next one is the server's number.
function RebirthMath.glowLine(state: any, step: number): (string, string)
	local rebirths = math.max(0, math.floor(tonumber(state.rebirths) or 0))
	local nextM = tonumber(state.nextRebirthMultiplier) or (1 + (rebirths + 1) * step)
	return RebirthMath.multiplierText(1 + rebirths * step), RebirthMath.multiplierText(nextM)
end

return RebirthMath
