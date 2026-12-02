--!strict
-- MoveWatch: the grab approach check (F06 fix round 1).
local expect = require("../lib/expect")
local MoveWatch = require("../../src/Shared/MoveWatch")
local RaidRules = require("../../src/Shared/RaidRules")
local Config = require("../../src/Shared/Config")
local fixtures = require("../lib/fixtures")

local tests = {}
local Live = Config.LiveRaid

tests["a normal walk-up is never a jump"] = function()
	local w = MoveWatch.new(0, 0, 0)
	for i = 1, 100 do
		expect.falsy(MoveWatch.step(w, i * 1.6, 0, i * 0.1), "16 studs/s sampled at 10 Hz")
	end
	expect.falsy(MoveWatch.recentJump(w, 10))
end

tests["a teleport in is a jump and blocks grabs for the block window"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 1, 0, 0.1)
	expect.truthy(MoveWatch.step(w, 120, 0, 0.2), "119 studs in 0.1 s")
	expect.truthy(MoveWatch.recentJump(w, 0.2))
	expect.truthy(MoveWatch.recentJump(w, 0.2 + Live.approachBlockSeconds - 0.01))
	expect.falsy(MoveWatch.recentJump(w, 0.2 + Live.approachBlockSeconds))
end

tests["a lag spike inside the allowance is not a jump"] = function()
	local w = MoveWatch.new(0, 0, 0)
	-- one second frozen, then a catch-up step of one second of running
	expect.falsy(MoveWatch.step(w, Live.approachMaxSpeed, 0, 1))
	expect.falsy(MoveWatch.recentJump(w, 1))
end

tests["a sustained fast run is caught"] = function()
	local w = MoveWatch.new(0, 0, 0)
	local jumped = false
	for i = 1, 40 do
		jumped = MoveWatch.step(w, i * 6, 0, i * 0.1) or jumped -- 60 studs/s
	end
	expect.truthy(jumped)
end

tests["a server push is not the player's movement"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 5, 0, 0.1)
	MoveWatch.shift(w, 40, 0) -- Lockdown pushed them out 40 studs
	expect.falsy(MoveWatch.step(w, 45.5, 0, 0.2))
	expect.falsy(MoveWatch.recentJump(w, 0.2))
end

tests["a respawn starts a fresh watch"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 120, 0, 0.1) -- jump
	local fresh = MoveWatch.new(300, 300, 0.2) -- new character, anchored at the server's spawn
	MoveWatch.block(fresh, 0.2 + Live.spawnGraceSeconds)
	expect.truthy(MoveWatch.recentJump(fresh, 0.2), "grabs are refused in the grace")
	expect.falsy(MoveWatch.step(fresh, 301, 300, 0.3), "an honest step from the spawn fits the budget")
end

tests["teleport during the grace, then grab after it is refused"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.block(w, Live.spawnGraceSeconds)
	expect.truthy(MoveWatch.step(w, 150, 0, 0.5), "the client's move in the grace is charged, not rebased")
	expect.truthy(MoveWatch.recentJump(w, Live.spawnGraceSeconds + 0.05), "still refused just after the grace")
	expect.falsy(MoveWatch.recentJump(w, 0.5 + Live.approachBlockSeconds))
end

tests["vertical movement and NaN"] = function()
	local w = MoveWatch.new(0, 0, 0)
	expect.falsy(MoveWatch.step(w, 0, 0, 0.1), "a fall changes only Y, which is not sampled")
	expect.truthy(MoveWatch.step(w, 0 / 0, 0, 0.2), "NaN counts as a jump")
end

tests["a server shift then an immediate grab is allowed"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 1, 0, 0.1)
	MoveWatch.rebase(w, 91, 0, 0.15) -- the server moved the player 90 studs (grapple, pocket exit)
	expect.falsy(MoveWatch.step(w, 91, 0, 0.2))
	expect.falsy(MoveWatch.recentJump(w, 0.2))
end

tests["a client teleport of the same distance is refused"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 1, 0, 0.1)
	expect.truthy(MoveWatch.step(w, 91, 0, 0.2))
	expect.truthy(MoveWatch.recentJump(w, 0.25))
end

tests["teleport then grapple then grab is refused"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 1, 0, 0.1)
	-- RaidService.serverMove samples first: the client's own 90 stud leg is charged
	expect.truthy(MoveWatch.step(w, 91, 0, 0.15))
	MoveWatch.shift(w, 25, 0) -- then the grapple's own 25 studs are the server's
	expect.falsy(MoveWatch.step(w, 116, 0, 0.2), "the server's leg is not charged again")
	expect.truthy(MoveWatch.recentJump(w, 0.2), "but the teleport still blocks the grab")
end

tests["grapple then grab is allowed when there was no teleport"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.step(w, 1, 0, 0.1)
	MoveWatch.step(w, 1.5, 0, 0.15) -- sampled just before the move: a walk
	MoveWatch.shift(w, 25, 0)
	expect.falsy(MoveWatch.step(w, 26.5, 0, 0.2))
	expect.falsy(MoveWatch.recentJump(w, 0.2))
end

tests["a grab inside the spawn grace is refused"] = function()
	local w = MoveWatch.new(0, 0, 0)
	MoveWatch.block(w, Live.spawnGraceSeconds)
	MoveWatch.rebase(w, 200, 200, 0.5) -- a rebase during the grace does not lift the block
	expect.truthy(MoveWatch.recentJump(w, 0.5))
	expect.truthy(MoveWatch.recentJump(w, Live.spawnGraceSeconds - 0.01))
	expect.falsy(MoveWatch.recentJump(w, Live.spawnGraceSeconds))
end

tests["canGrabLive refuses TooFast only after the other checks pass"] = function()
	local owner = fixtures.veteran(2, 1_800_000_000)
	fixtures.give(owner, fixtures.critter("pad1", "crescent_fox", "Pad", 1))
	local g: RaidRules.LiveGrab = {
		flagsAllow = true,
		raiderUserId = 1,
		raiderReady = true,
		ownerUserId = 2,
		ownerProfile = owner,
		lockdownBlocked = false,
		padIndex = 1,
		carrying = false,
		isLocked = function(_uid: string): boolean
			return false
		end,
		inFlightForOwner = 0,
		inFlightForPair = 0,
		distance = 4,
		recentJump = true,
		now = 1_800_000_000,
	}
	local ok, reason = RaidRules.canGrabLive(g)
	expect.falsy(ok)
	expect.eq(reason, RaidRules.Reason.TooFast)
	g.distance = 50
	_, reason = RaidRules.canGrabLive(g)
	expect.eq(reason, RaidRules.Reason.OutOfRange)
	g.distance, g.recentJump = 4, false
	expect.truthy((RaidRules.canGrabLive(g)))
end

return tests
