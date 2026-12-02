--!strict
--[[
	StealMath (owner: ui agent): pure helpers for the on-screen Steal hold button on touch.
	The button only mirrors a ProximityPrompt the engine already shows; the server times the
	hold and decides the grab. Nothing here is a price or an amount.
]]

local StealMath = {}

-- Fill of the hold ring, 0..1. No hold (elapsed nil) or a bad duration reads as empty; a zero
-- duration prompt (a tap) is full the moment it is held.
function StealMath.progress(elapsed: number?, duration: number): number
	if elapsed == nil or elapsed ~= elapsed or elapsed < 0 then
		return 0
	end
	if duration ~= duration or duration <= 0 then
		return 1
	end
	return math.clamp(elapsed / duration, 0, 1)
end

export type Candidate = { distance: number }

-- Index of the nearest shown prompt (ties to the earlier one), nil when none is shown.
function StealMath.nearest(candidates: { Candidate }): number?
	local best: number? = nil
	local bestDistance = math.huge
	for i, c in candidates do
		if c.distance < bestDistance then
			best, bestDistance = i, c.distance
		end
	end
	return best
end

-- Seconds left on the hold, rounded up to a tenth, for the caption ("0.6s"); nil when idle.
function StealMath.remaining(elapsed: number?, duration: number): number?
	if elapsed == nil then
		return nil
	end
	return math.max(0, math.ceil((duration - elapsed) * 10 - 1e-9) / 10)
end

return StealMath
