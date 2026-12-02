--!strict
--[[
	Plots (owner: raid agent): pure den-plot assignment and greybox layout math.

	Assignment: each player gets the lowest free plot. When the server is full, later joiners
	wait in join order and get the next plot that frees up. Everything is keyed by userId, so
	the server's DenWorldService just forwards PlayerAdded / PlayerRemoving here.

	Layout: two rows of dens on either side of a street, with a round plaza at the origin.
	Coordinates are studs on the ground plane (x, z). Each den has a local frame where local +z
	points at the street ("front"), so pads, spawn and sign mirror correctly on both rows.
	These numbers are world-building constants, not tuning values, so they live here rather
	than in Config.luau.

	Pads (P2.3): every den has room for maxPads pads in a padColumns-wide grid, filled from the
	front row (nearest the street) toward the back. How many are shown and usable follows the
	owner's den level through Economy.padCount (economy owns that curve); this file only says
	where pad N sits. The grid stays inside |x| < padKeepOutX so the economy station at local
	x = +/-20 (IncomeService) stays clear.
]]

local Plots = {}

Plots.Layout = table.freeze({
	plotCount = 8,
	maxPads = 30, -- the most pads a den can have (Economy.padCount reaches it at level 49)
	plotSize = 56, -- square den footprint
	plotSpacing = 68, -- centre to centre along a row (12 stud gap between dens)
	rowOffset = 64, -- each row's centre line sits this far from the plaza centre
	plazaRadius = 24,
	padColumns = 6,
	padSize = 5,
	padPitchX = 6, -- centre to centre across a row
	padPitchZ = 7, -- centre to centre between rows
	padFrontZ = 17, -- local z of the front row (pads 1-6); each later row is padPitchZ further back
	padKeepOutX = 18, -- pads stay inside |x| < this (the economy station stands at x = +/-20)
	spawnZ = -18, -- local z of the spawn point, behind the pads
	signZ = -26, -- local z of the owner sign, at the back of the den
	vaultX = 15, -- vault door prop, back right of the sign
	vaultZ = -24,
	lanternX = -15, -- the den's one lamp, back left of the sign
	lanternZ = -24,
	-- The tutorial den (P2.6r, D-064): a small round den on the street in front of each den, at
	-- den-local (tutorialX, tutorialZ), clear of every den, the plaza, lamps and street props.
	tutorialX = 0,
	tutorialZ = 42, -- 14 studs past the den's front border (local z = plotSize / 2)
	tutorialRadius = 5,
	-- The Shop stall (F18, D1): a landmark on each den's street frontage, left of the tutorial den,
	-- in frame from the den spawn. Footprint stallSize (x, z); its front faces back at the den.
	stallX = -13,
	stallZ = 36,
	stallSize = 8,
	stallDepth = 4,
	stallHeight = 6,
	-- Night event wisp markers (F23): a ring on the plaza, clear of the PlazaSpawn pad at the centre.
	wispSpotCount = 6,
	wispRingRadius = 15,
	wispHoverHeight = 3, -- studs above the plaza floor
})

local L = Plots.Layout
local PER_ROW = L.plotCount // 2

export type State = {
	plotCount: number,
	ownerOf: { [number]: number }, -- plot -> userId
	plotOf: { [number]: number }, -- userId -> plot
	waiting: { number }, -- userIds without a plot, in join order
}

function Plots.new(plotCount: number?): State
	return {
		plotCount = plotCount or L.plotCount,
		ownerOf = {},
		plotOf = {},
		waiting = {},
	}
end

function Plots.plotOf(state: State, userId: number): number?
	return state.plotOf[userId]
end

function Plots.ownerOf(state: State, plot: number): number?
	return state.ownerOf[plot]
end

function Plots.freeCount(state: State): number
	local used = 0
	for _ in state.ownerOf do
		used += 1
	end
	return state.plotCount - used
end

function Plots.isWaiting(state: State, userId: number): boolean
	return table.find(state.waiting, userId) ~= nil
end

-- Gives `userId` a plot and returns it. Idempotent: a player who already has a plot keeps it.
-- Returns nil when the server is full; the player is queued for the next freed plot.
function Plots.assign(state: State, userId: number): number?
	local existing = state.plotOf[userId]
	if existing then
		return existing
	end
	for plot = 1, state.plotCount do
		if state.ownerOf[plot] == nil then
			state.ownerOf[plot] = userId
			state.plotOf[userId] = plot
			return plot
		end
	end
	if not Plots.isWaiting(state, userId) then
		table.insert(state.waiting, userId)
	end
	return nil
end

-- Frees `userId`'s plot (or drops them from the queue). Idempotent.
-- Returns the freed plot, and the waiting userId that was moved into it, if any.
function Plots.release(state: State, userId: number): (number?, number?)
	local queued = table.find(state.waiting, userId)
	if queued then
		table.remove(state.waiting, queued)
	end
	local plot = state.plotOf[userId]
	if plot == nil then
		return nil, nil
	end
	state.plotOf[userId] = nil
	state.ownerOf[plot] = nil
	local promoted = table.remove(state.waiting, 1)
	if promoted ~= nil then
		state.ownerOf[plot] = promoted
		state.plotOf[promoted] = plot
	end
	return plot, promoted
end

local function checkPlot(plot: number)
	assert(plot >= 1 and plot <= L.plotCount and plot % 1 == 0, `invalid plot {plot}`)
end

-- Centre of a plot, and which way its front faces along z (+1 or -1).
function Plots.center(plot: number): (number, number, number)
	checkPlot(plot)
	local col = (plot - 1) % PER_ROW
	local rowSign = if plot <= PER_ROW then -1 else 1
	local x = (col - (PER_ROW - 1) / 2) * L.plotSpacing
	return x, rowSign * L.rowOffset, -rowSign
end

-- Converts a den-local position to world x, z.
function Plots.toWorld(plot: number, localX: number, localZ: number): (number, number)
	local cx, cz, facing = Plots.center(plot)
	return cx + facing * localX, cz + facing * localZ
end

-- Den-local position of pad 1..maxPads. Pads 1-6 are the front row, 7-12 the next, and so on.
function Plots.padLocal(pad: number): (number, number)
	assert(pad >= 1 and pad <= L.maxPads and pad % 1 == 0, `invalid pad {pad}`)
	local col = (pad - 1) % L.padColumns
	local row = (pad - 1) // L.padColumns
	return (col - (L.padColumns - 1) / 2) * L.padPitchX, L.padFrontZ - row * L.padPitchZ
end

function Plots.padPosition(plot: number, pad: number): (number, number)
	local lx, lz = Plots.padLocal(pad)
	return Plots.toWorld(plot, lx, lz)
end

-- World x, z of the centre of this den's tutorial den (its one pad). Outside every plot, so a
-- carry from it always crosses the street before it reaches the owner's den.
function Plots.tutorialPosition(plot: number): (number, number)
	return Plots.toWorld(plot, L.tutorialX, L.tutorialZ)
end

function Plots.spawnPosition(plot: number): (number, number)
	return Plots.toWorld(plot, 0, L.spawnZ)
end

-- Is (x, z) on the plot's footprint? The border line counts as inside.
function Plots.isInside(plot: number, x: number, z: number): boolean
	local cx, cz = Plots.center(plot)
	local half = L.plotSize / 2
	return math.abs(x - cx) <= half and math.abs(z - cz) <= half
end

-- Where to put someone at (x, z) so they stand `margin` studs outside the plot, moved straight
-- out through the nearest edge (Lockdown push-back). A point already outside is returned as is.
function Plots.pushOutside(plot: number, x: number, z: number, margin: number): (number, number)
	if not Plots.isInside(plot, x, z) then
		return x, z
	end
	local cx, cz = Plots.center(plot)
	local half = L.plotSize / 2
	local dx, dz = x - cx, z - cz
	local out = half + margin
	if half - math.abs(dx) <= half - math.abs(dz) then
		return cx + (if dx < 0 then -out else out), z
	end
	return x, cz + (if dz < 0 then -out else out)
end

-- Where the night event's wisps may appear: wispSpotCount (x, z) points on a ring of
-- wispRingRadius around the plaza centre. Always inside plazaRadius and well clear of PlazaSpawn.
function Plots.wispSpots(): { { x: number, z: number } }
	local spots = {}
	for index = 1, L.wispSpotCount do
		local angle = (index - 1) / L.wispSpotCount * 2 * math.pi + math.pi / 6
		table.insert(spots, { x = math.cos(angle) * L.wispRingRadius, z = math.sin(angle) * L.wispRingRadius })
	end
	return spots
end

-- Which plot (x, z) is in, or nil for the street, plaza and outside the map.
function Plots.plotAt(x: number, z: number): number?
	for plot = 1, L.plotCount do
		if Plots.isInside(plot, x, z) then
			return plot
		end
	end
	return nil
end

return Plots
