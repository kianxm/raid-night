--!strict
--[[
	MoveWatch: is a raider's recent movement possible on foot? Pure: the caller passes positions
	and a clock (seconds, any monotonic source), nothing here reads the engine.

	The same budget idea as RaidRules.carryStep. The budget refills at approachMaxSpeed, holds at
	most approachLagSeconds of that plus approachSlackStuds, and each sample pays the X/Z distance
	moved. A teleport costs more than the budget holds, so the sample is a jump and grabs are
	refused until approachBlockSeconds pass. A lag freeze followed by one catch-up step stays inside
	the allowance. The caller starts a new watch after a respawn (a new root part) and calls shift
	with the server's own pushes (Lockdown push-out), so neither counts as the player's movement.
]]
local Config = require("./Config")

local MoveWatch = {}

export type Watch = {
	x: number,
	z: number,
	at: number,
	budget: number,
	blockedUntil: number, -- grabs are refused while now < this
}

local function cap(): number
	local live = Config.LiveRaid
	return live.approachMaxSpeed * live.approachLagSeconds + live.approachSlackStuds
end

function MoveWatch.new(x: number, z: number, now: number): Watch
	return { x = x, z = z, at = now, budget = cap(), blockedUntil = -math.huge }
end

-- The server moved the player by (dx, dz): move the last sample too, so the next step charges
-- only what the player moved.
function MoveWatch.shift(watch: Watch, dx: number, dz: number)
	watch.x += dx
	watch.z += dz
end

-- The server teleported the player (grapple, pocket entry or exit, den spawn) to (x, z): the
-- watch jumps there with no charge and the budget stays as it was.
function MoveWatch.rebase(watch: Watch, x: number, z: number, now: number)
	watch.x, watch.z, watch.at = x, z, now
end

-- Grabs are refused until `untilAt` (the spawn grace).
function MoveWatch.block(watch: Watch, untilAt: number)
	watch.blockedUntil = math.max(watch.blockedUntil, untilAt)
end

-- One sample. Returns true when it was a jump (more ground than the budget allows).
function MoveWatch.step(watch: Watch, x: number, z: number, now: number): boolean
	local live = Config.LiveRaid
	local dt = math.max(now - watch.at, 0)
	local dx, dz = x - watch.x, z - watch.z
	local moved = math.sqrt(dx * dx + dz * dz)
	local budget = math.min(cap(), watch.budget + live.approachMaxSpeed * dt) - moved
	watch.x, watch.z, watch.at = x, z, now
	if not (budget >= 0) then -- NaN fails too
		watch.budget = 0
		watch.blockedUntil = now + live.approachBlockSeconds
		return true
	end
	watch.budget = budget
	return false
end

-- Did a jump happen recently enough that a grab must be refused?
function MoveWatch.recentJump(watch: Watch, now: number): boolean
	return now < watch.blockedUntil
end

return MoveWatch
