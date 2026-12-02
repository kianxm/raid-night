--!strict
-- Async raids in pocket dens (P1.3): start checks, pocket layout, guards, traps, movement, grabs.
local expect = require("../lib/expect")
local fixtures = require("../lib/fixtures")
local RaidRules = require("../../src/Shared/RaidRules")
local Matchmaking = require("../../src/Shared/Matchmaking")
local Profile = require("../../src/Shared/Profile")
local Config = require("../../src/Shared/Config")
local Escrow = require("../../src/Shared/Escrow")
local Types = require("../../src/Shared/Types")

local NOW = 1_800_000_000
local Reason = RaidRules.Reason
local P = RaidRules.Pocket

local function setup()
	local raider = fixtures.veteran(1, NOW)
	local defender = fixtures.veteran(2, NOW)
	fixtures.give(defender, fixtures.critter("pad1", "crescent_fox", "Pad", 1))
	fixtures.give(defender, fixtures.critter("pad2", "dusk_mouse", "Pad", 2))
	fixtures.give(defender, fixtures.critter("vault1", "storm_hare", "Vault"))
	fixtures.give(defender, fixtures.critter("guard1", "dusk_mouse", "Guard"))
	defender.stored = 1000
	local snapshot = Matchmaking.buildSnapshot(defender, NOW)
	return raider, defender, snapshot
end

local function start(raider: Types.PlayerProfile, snapshot: Types.DenSnapshot?, over: { [string]: any }?)
	local a: RaidRules.AsyncStart = {
		flagsAllow = true,
		raider = raider,
		hasDen = true,
		busy = false,
		targetUserId = 2,
		snapshot = snapshot,
		raiderBlocked = nil,
		defenderOnline = false,
		inBand = true,
		defenderLossesToday = 0,
		revengeRaidId = nil,
		now = NOW,
	}
	for k, v in over or {} do
		(a :: any)[k] = v
	end
	if (a :: any).noRaider then
		a.raider = nil
	end
	return RaidRules.canStartAsync(a)
end

local tests = {}

tests["a normal async raid can start"] = function()
	local raider, _, snapshot = setup()
	local ok, reason, token = start(raider, snapshot)
	expect.truthy(ok, `refused: {reason}`)
	expect.eq(token, nil)
end

tests["start refusals, in order"] = function()
	local raider, _, snapshot = setup()
	expect.eq(select(2, start(raider, snapshot, { flagsAllow = false })), Reason.SwitchedOff)
	expect.eq(select(2, start(raider, snapshot, { noRaider = true })), Reason.RaiderNotReady)
	expect.eq(select(2, start(raider, snapshot, { hasDen = false })), Reason.RaiderNotReady)
	expect.eq(select(2, start(raider, snapshot, { busy = true })), Reason.AlreadyRaiding)
	expect.eq(select(2, start(raider, snapshot, { targetUserId = 1 })), Reason.Self)
	expect.eq(select(2, start(raider, nil)), Reason.NoSnapshot)
	expect.eq(select(2, start(raider, snapshot, { targetUserId = 3 })), Reason.NoSnapshot, "snapshot of someone else")
	expect.eq(select(2, start(raider, snapshot, { defenderOnline = true })), Reason.DefenderOnline)
	expect.eq(
		select(2, start(raider, snapshot, { defenderLossesToday = Config.Limits.maxLossesPerDay })),
		Reason.DefenderLossCap
	)
end

tests["a den outside the raider's power bands is refused; revenge is exempt"] = function()
	local raider, _, snapshot = setup()
	expect.eq(select(2, start(raider, snapshot, { inBand = false })), Reason.OutOfBand)
	raider.revengeTokens.r = { raidId = "r", targetUserId = 2, expiresAt = NOW + 60, shieldBypassUsed = false }
	local ok, reason = start(raider, snapshot, { inBand = false, revengeRaidId = "r" })
	expect.truthy(ok, `revenge refused for power: {reason}`)
	-- The band test itself is the portal list's (Matchmaking.bandsToRead).
	expect.truthy(Matchmaking.inBand(100, 100), "same power")
	expect.falsy(Matchmaking.inBand(10, 100000), "a tiny den cannot reach a giant")
	expect.falsy(Matchmaking.inBand(100000, 10), "nor the other way")
end

tests["blocks refuse both ways, whatever the target list said"] = function()
	local raider, _, snapshot = setup()
	expect.eq(select(2, start(raider, snapshot, { raiderBlocked = { 2 } })), Reason.Blocked, "raider blocked them")
	snapshot.blockedUserIds = { 1 }
	expect.eq(select(2, start(raider, snapshot)), Reason.Blocked, "they blocked the raider")
end

tests["an unknown own list refuses as Blocked, after the public checks"] = function()
	local raider, _, snapshot = setup()
	snapshot.shieldUntil = NOW + 3600
	expect.eq(select(2, start(raider, snapshot, { raiderBlocked = { 2 } })), Reason.Shielded, "ordering kept")
	snapshot.shieldUntil = 0
	expect.eq(select(2, start(raider, snapshot, { raiderBlocked = { 2 } })), Reason.Blocked, "open target")
	expect.eq(RaidRules.publicRefusal(Reason.Blocked), "Unavailable")
end

tests["a revenge id must be the raider's own open token against this target"] = function()
	local raider, _, snapshot = setup()
	snapshot.shieldUntil = NOW + 3600
	expect.eq(select(2, start(raider, snapshot)), Reason.Shielded)
	expect.eq(select(2, start(raider, snapshot, { revengeRaidId = "nope" })), Reason.RevengeExpired)
	raider.revengeTokens.other = { raidId = "other", targetUserId = 9, expiresAt = NOW + 60, shieldBypassUsed = false }
	expect.eq(select(2, start(raider, snapshot, { revengeRaidId = "other" })), Reason.RevengeExpired, "wrong target")
	raider.revengeTokens.old = { raidId = "old", targetUserId = 2, expiresAt = NOW, shieldBypassUsed = false }
	expect.eq(select(2, start(raider, snapshot, { revengeRaidId = "old" })), Reason.RevengeExpired, "expired")
	raider.revengeTokens.r = { raidId = "r", targetUserId = 2, expiresAt = NOW + 60, shieldBypassUsed = false }
	local ok, reason, token = start(raider, snapshot, { revengeRaidId = "r" })
	expect.truthy(ok, `refused: {reason}`)
	expect.eq((token :: any).raidId, "r")
end

tests["async revenge ignores the target's block list but honours the revenger's own"] = function()
	local raider, _, snapshot = setup()
	raider.revengeTokens.r = { raidId = "r", targetUserId = 2, expiresAt = NOW + 60, shieldBypassUsed = false }
	snapshot.blockedUserIds = { 1 } -- the original raider blocked their victim
	local ok, reason = start(raider, snapshot, { revengeRaidId = "r" })
	expect.truthy(ok, `revenge cancelled by the target's block list: {reason}`)
	expect.eq(select(2, start(raider, snapshot)), Reason.Blocked, "a normal raid still honours it")
	expect.eq(
		select(2, start(raider, snapshot, { revengeRaidId = "r", raiderBlocked = { 2 } })),
		Reason.Blocked,
		"the revenger's own list still refuses a revenge"
	)
	snapshot.blockedUserIds = {}
	expect.eq(select(2, start(raider, snapshot, { raiderBlocked = { 2 } })), Reason.Blocked, "normal, own list")
	raider.revengeTokens.r = nil -- spent
	snapshot.blockedUserIds = { 1 }
	expect.eq(select(2, start(raider, snapshot, { revengeRaidId = "r" })), Reason.RevengeExpired, "spent token")
end

tests["an InFlight revenge escape cannot be followed by a second raid on the same token"] = function()
	local raider, _, snapshot = setup()
	snapshot.shieldUntil = NOW + 3600
	raider.revengeTokens.r = { raidId = "r", targetUserId = 2, expiresAt = NOW + 600, shieldBypassUsed = false }
	expect.truthy(start(raider, snapshot, { revengeRaidId = "r" }), "the first revenge starts")
	-- R1 escaped and came back InFlight: its record is open in the raider's Open_ index, the token stays.
	local index: Types.EscrowOpenIndex = { r1 = { role = "Raider", createdAt = NOW } }
	local record = { raidId = "r1", revengeRaidId = "r", state = "Debited" } :: any
	local open = Escrow.revengeTokenOpen(index, { r1 = record }, "r", NOW + 400, 900)
	expect.truthy(open, "the open record names the token")
	local ok, reason = start(raider, snapshot, { revengeRaidId = "r", revengeSettling = open })
	expect.falsy(ok)
	expect.eq(reason, Reason.RevengeBusy, "second raid refused: busy, not expired")
	expect.eq(RaidRules.publicRefusal(reason), "Busy", "publicly Busy, never RevengeExpired")
	-- Longer than the 360 s lock TTL, and after a crash: the index still holds it.
	expect.truthy(Escrow.revengeTokenOpen(index, { r1 = record }, "r", NOW + 5000, 900), "survives a long recovery")
	-- Other tokens, defender entries and terminal records do not block.
	expect.falsy(Escrow.revengeTokenOpen(index, { r1 = record }, "other", NOW, 900), "another token")
	expect.falsy(
		Escrow.revengeTokenOpen({ r1 = { role = "Defender", createdAt = NOW } }, { r1 = record }, "r", NOW, 900)
	)
	record.state = "Committed"
	expect.falsy(Escrow.revengeTokenOpen(index, { r1 = record }, "r", NOW, 900), "settled")
	-- An entry whose record is not readable yet may be mid-create: closed while young, free once stale.
	expect.truthy(Escrow.revengeTokenOpen(index, {}, "r", NOW + 10, 900), "young record-less entry")
	expect.falsy(Escrow.revengeTokenOpen(index, {}, "r", NOW + 901, 900), "stale record-less entry")
	expect.truthy(start(raider, snapshot, { revengeRaidId = "r", revengeSettling = false }), "free again")
end

tests["a lock refusal is public and comes before the private checks"] = function()
	local raider, _, snapshot = setup()
	snapshot.blockedUserIds = { 1 }
	expect.eq(select(2, start(raider, snapshot, { lockRefusal = "Locked" })), Reason.Locked)
	expect.eq(select(2, start(raider, snapshot, { lockRefusal = "Locked", defenderOnline = true })), Reason.Locked)
	snapshot.blockedUserIds = {}
	expect.eq(select(2, start(raider, snapshot, { lockRefusal = "Locked" })), Reason.Locked, "unblocked: same answer")
	expect.eq(select(2, start(raider, snapshot, { defenderOnline = true })), Reason.DefenderOnline)
	raider.revengeTokens.r = { raidId = "r", targetUserId = 2, expiresAt = NOW + 60, shieldBypassUsed = false }
	expect.eq(
		select(2, start(raider, snapshot, { lockRefusal = "Locked", revengeRaidId = "x" })),
		Reason.RevengeExpired,
		"RevengeExpired stays first"
	)
	raider.pairRaidsToday = { ["2"] = Config.Limits.maxRaidsPerPairPerDay }
	expect.eq(select(2, start(raider, snapshot, { lockRefusal = "Locked" })), Reason.PairLimit, "PairLimit stays first")
end

tests["a den with nothing on its pads cannot be raided"] = function()
	local raider, defender = setup()
	defender.critters.pad1 = nil
	defender.critters.pad2 = nil
	expect.eq(select(2, start(raider, Matchmaking.buildSnapshot(defender, NOW))), Reason.NothingOnPad)
end

tests["fresh presence means online"] = function()
	expect.truthy(RaidRules.presenceFresh(NOW - 10, NOW))
	expect.falsy(RaidRules.presenceFresh(NOW - P.presenceFreshSeconds, NOW))
	expect.falsy(RaidRules.presenceFresh(nil, NOW))
end

tests["the client view holds pad critters only, with no Glow or block list"] = function()
	local _, _, snapshot = setup()
	snapshot.blockedUserIds = { 77 }
	local view = RaidRules.pocketView(snapshot)
	expect.eq(#view, 2)
	expect.eq(view[1].uid, "pad1")
	expect.eq(view[2].uid, "pad2")
	for _, row in view do
		local keys = 0
		for key in row :: any do
			keys += 1
			expect.truthy(key == "uid" or key == "speciesId" or key == "mutation" or key == "padIndex", key)
		end
		expect.eq(keys, 4)
	end
end

tests["layout: pads, traps clamped onto the floor, one route per guard, capped"] = function()
	local _, defender = setup()
	fixtures.give(defender, fixtures.critter("bad", "dusk_mouse", "Pad", 99))
	fixtures.give(defender, fixtures.critter("zdup", "dusk_mouse", "Pad", 1))
	for i = 1, 6 do
		fixtures.give(defender, fixtures.critter(`g{i}`, "dusk_mouse", "Guard"))
	end
	for i = 1, 20 do
		table.insert(defender.traps, { kind = "Net", level = i, gridX = i - 5, gridY = 100 })
	end
	local snapshot = Matchmaking.buildSnapshot(defender, NOW)
	local layout = RaidRules.pocketLayout(snapshot)
	expect.truthy(layout.pads[1] and layout.pads[2])
	expect.eq(layout.pads[99], nil, "a pad the pocket cannot lay out")
	expect.eq(layout.uids.bad, nil)
	expect.eq(layout.uids.zdup, nil, "a second critter on pad 1 is not grabbable")
	expect.eq(#layout.traps, P.maxTraps)
	for _, trap in layout.traps do
		expect.truthy(math.abs(trap.x) < P.size / 2 and math.abs(trap.z) < P.size / 2)
		expect.truthy(trap.level <= 10)
		expect.truthy(trap.z <= P.spawnZ - 8, "no trap on the spawn")
	end
	expect.eq(#layout.guardRoutes, P.maxGuards)
	for padIndex = 1, P.maxPads do
		local pad = RaidRules.pocketPad(padIndex) :: RaidRules.Point
		expect.truthy(
			math.abs(pad.x) < P.size / 2 and pad.z < P.spawnZ,
			`pad {padIndex} on the floor, behind the spawn`
		)
	end
end

tests["guards patrol, chase what they see, give up, and tag"] = function()
	local route = { { x = -10, z = 0 }, { x = 10, z = 0 } }
	local g = RaidRules.newGuard(route)
	for _ = 1, 40 do
		expect.falsy(RaidRules.guardStep(g, route, nil, nil, 0.1, false))
	end
	expect.truthy(g.x > -10, "walked along its line")
	expect.falsy(g.chasing)
	-- A raider in sight gets chased; far away is forgotten.
	expect.falsy(RaidRules.guardStep(g, route, g.x + P.guardSightRange - 1, 0, 0.1, false))
	expect.truthy(g.chasing)
	RaidRules.guardStep(g, route, g.x + P.guardLoseRange + 5, 0, 0.1, false)
	expect.falsy(g.chasing)
	-- An alert makes it chase from anywhere.
	RaidRules.guardStep(g, route, g.x + 100, 0, 0.1, true)
	expect.truthy(g.chasing)
	-- A standing raider is caught.
	local tagged = false
	local rx, rz = g.x + 10, g.z
	for _ = 1, 100 do
		tagged = RaidRules.guardStep(g, route, rx, rz, 0.1, false) or tagged
		if tagged then
			break
		end
	end
	expect.truthy(tagged)
	expect.truthy(RaidRules.guardStep(RaidRules.newGuard(route), route, -10, 1, 0, false), "in range tags at once")
end

tests["guards outrun a Medium carry and lose to a walker"] = function()
	expect.truthy(P.guardChaseSpeed > 16 * RaidRules.carrySpeedMultiplier("Medium"))
	expect.truthy(P.guardChaseSpeed < 16)
end

tests["trap effects"] = function()
	expect.eq(RaidRules.trapEffect("Net", 4).slow, 0)
	expect.eq(RaidRules.trapEffect("SlowPuddle", 2).seconds, 3)
	expect.truthy(RaidRules.trapEffect("AlarmMoth", 1).alertSeconds > 0)
	expect.truthy(RaidRules.trapEffect("Trapdoor", 1).sendBack)
	local trap: RaidRules.PocketTrap = { kind = "Net", level = 1, x = 0, z = 0 }
	expect.truthy(RaidRules.trapHit(trap, P.trapRadius, 0))
	expect.falsy(RaidRules.trapHit(trap, P.trapRadius + 0.1, 0))
end

local function step(over: { [string]: any })
	local s: RaidRules.PocketStep = {
		x = 0,
		z = 0,
		height = 3,
		moved = 1,
		dt = 0.1,
		walkSpeed = 12,
		budget = RaidRules.carryStartBudget(),
		carrying = true,
	}
	for k, v in over do
		(s :: any)[k] = v
	end
	return RaidRules.pocketStep(s)
end

tests["pocket movement: a carried teleport to the gate never escapes"] = function()
	expect.eq(step({}), "Continue")
	expect.eq(step({ moved = 40, z = P.gateZ }), "TooFast")
	expect.eq(step({ moved = 40, z = P.gateZ, carrying = false }), "AtGate", "nothing carried: no budget")
	expect.eq(step({ moved = 0 / 0 }), "TooFast", "NaN")
	expect.eq(step({ height = P.maxHeight + 1 }), "TooHigh")
	expect.eq(step({ x = P.size / 2 + P.boundsMargin + 1 }), "OutOfBounds")
	expect.eq(step({ z = P.gateZ - P.gateRadius }), "AtGate")
end

tests["async grabs: timer, carry, snapshot, laid out, range"] = function()
	local _, defender = setup()
	fixtures.give(defender, fixtures.critter("zdup", "dusk_mouse", "Pad", 1))
	local snapshot = Matchmaking.buildSnapshot(defender, NOW)
	local layout = RaidRules.pocketLayout(snapshot)
	local function grab(uid: any, carrying: boolean?, distance: number?, now: number?)
		return RaidRules.canGrabAsync(snapshot, layout, uid, carrying == true, distance or 2, now or NOW, NOW + 10)
	end
	local ok, reason, critter = grab("pad1")
	expect.truthy(ok, `refused: {reason}`)
	expect.eq((critter :: any).uid, "pad1")
	expect.eq(select(2, grab("pad1", false, 2, NOW + 10)), Reason.TimeUp)
	expect.eq(select(2, grab(42)), Reason.BadRequest)
	expect.eq(select(2, grab("pad1", true)), Reason.AlreadyCarrying)
	expect.eq(select(2, grab("vault1")), Reason.NotInSnapshot, "vault critters are never in a snapshot")
	expect.eq(select(2, grab("guard1")), Reason.NotStealable)
	expect.eq(select(2, grab("zdup")), Reason.NotStealable, "not laid out")
	expect.eq(select(2, grab("pad1", false, Config.LiveRaid.grabRange + 0.1)), Reason.OutOfRange)
	expect.eq(select(2, grab("pad1", false, 0 / 0)), Reason.OutOfRange)
end

tests["raidLogSeenAt: an old save without it reads as never"] = function()
	local old = Profile.new(5, NOW)
	expect.eq(RaidRules.raidLogSeenAt(Profile.prepare(old, 5, NOW)), 0)
	old.raidLogSeenAt = NOW - 5
	expect.eq(RaidRules.raidLogSeenAt(old), NOW - 5)
end

tests["asyncEscapeOutcome: Committed reports what the raider's credit holds, never the estimate"] = function()
	local shield = NOW + Config.Shield.afterSuccessfulRaidSeconds
	local both = RaidRules.asyncEscapeOutcome("Committed", {
		role = "Credit",
		at = NOW,
		critter = fixtures.critter("pad1", "crescent_fox", "Inventory"),
		glow = 37,
	}, "crescent_fox", 250, NOW)
	expect.eq(both.escaped, true)
	expect.eq(both.pending, false)
	expect.eq(both.speciesId, "crescent_fox")
	expect.eq(both.glow, 37, "the Glow actually credited, not the snapshot's 250")
	expect.eq(both.shieldUntil, shield)

	local glowOnly =
		RaidRules.asyncEscapeOutcome("Committed", { role = "Credit", at = NOW, glow = 12 }, "crescent_fox", 250, NOW)
	expect.eq(glowOnly.escaped, true, "Glow alone still counts as loot")
	expect.eq(glowOnly.speciesId, nil, "the critter had left its pad or the den hit its loss cap")

	local empty =
		RaidRules.asyncEscapeOutcome("Committed", { role = "Credit", at = NOW, glow = 0 }, "crescent_fox", 250, NOW)
	expect.eq(empty.escaped, false, "nothing moved")
	expect.eq(empty.pending, false)
	expect.eq(empty.shieldUntil, shield, "an Async debit always shields the den")

	local debit =
		RaidRules.asyncEscapeOutcome("Committed", { role = "Debit", at = NOW, glow = 5 }, "crescent_fox", 9, NOW)
	expect.eq(debit.escaped, false, "a Debit entry is never read as the raider's credit")
	expect.eq(debit.pending, true)
end

tests["asyncEscapeOutcome: InFlight is on its way; Refused moved nothing"] = function()
	local flight = RaidRules.asyncEscapeOutcome("InFlight", nil, "dusk_mouse", 80.7, NOW)
	expect.eq(flight.escaped, false)
	expect.eq(flight.pending, true)
	expect.eq(flight.speciesId, "dusk_mouse")
	expect.eq(flight.glow, 80, "the estimate, floored")
	expect.eq(flight.shieldUntil, NOW + Config.Shield.afterSuccessfulRaidSeconds, "Async records are never voided")
	expect.eq(RaidRules.asyncEscapeOutcome("InFlight", nil, "dusk_mouse", 0 / 0, NOW).glow, 0)
	expect.eq(RaidRules.asyncEscapeOutcome("InFlight", nil, "dusk_mouse", -4, NOW).glow, 0)

	for _, status in { "Refused", "Weird" } do
		local refused =
			RaidRules.asyncEscapeOutcome(status, { role = "Credit", at = NOW, glow = 9 }, "dusk_mouse", 80, NOW)
		expect.eq(refused.escaped, false, status)
		expect.eq(refused.pending, false, status)
		expect.eq(refused.glow, 0, status)
		expect.eq(refused.speciesId, "dusk_mouse", "what was carried")
		expect.eq(refused.shieldUntil, 0, "no shield: nothing landed")
	end
end

tests["replayEndEvent: escape, timeout and tag close the track; other ends leave no mark"] = function()
	expect.eq(RaidRules.replayEndEvent("Escaped"), "Escape")
	expect.eq(RaidRules.replayEndEvent("Timeout"), "Timeout")
	expect.eq(RaidRules.replayEndEvent("Tagged"), "Tag")
	for _, reason in { "Retreat", "Left", "Error", "" } do
		expect.eq(RaidRules.replayEndEvent(reason), nil, reason)
	end
end

tests["StartRaid refusals reach the client as public codes only"] = function()
	expect.eq(RaidRules.publicRefusal(Reason.Shielded), "Shielded")
	expect.eq(RaidRules.publicRefusal(Reason.NewPlayerProtection), "Shielded")
	expect.eq(RaidRules.publicRefusal(Reason.DefenderLossCap), "Shielded")
	expect.eq(RaidRules.publicRefusal(Reason.OutOfBand), "OutOfBand")
	expect.eq(RaidRules.publicRefusal("Locked"), "Locked")
	expect.eq(RaidRules.publicRefusal(Reason.PairLimit), "PairLimit")
	expect.eq(RaidRules.publicRefusal(Reason.RevengeExpired), "RevengeExpired")
	expect.eq(RaidRules.publicRefusal(Reason.Blocked), "Unavailable", "never leaks a block")
	expect.eq(RaidRules.publicRefusal(Reason.DefenderOnline), "Unavailable")
	expect.eq(RaidRules.publicRefusal("PresenceUnknown"), "Unavailable")
	expect.eq(RaidRules.publicRefusal(nil), "Unavailable")
end

tests["private refusals come last: a blocked or online target gets the same public reason as an open one"] = function()
	local raider, _, snapshot = setup()
	local shielded = Config.Limits.maxLossesPerDay
	for _, over in
		{
			{ inBand = false },
			{ defenderLossesToday = shielded },
		}
	do
		local _, plain = start(raider, snapshot, over)
		local _, online = start(
			raider,
			snapshot,
			{ inBand = over.inBand, defenderLossesToday = over.defenderLossesToday, defenderOnline = true }
		)
		local _, blocked = start(
			raider,
			snapshot,
			{ inBand = over.inBand, defenderLossesToday = over.defenderLossesToday, raiderBlocked = { 2 } }
		)
		expect.truthy(plain ~= nil and plain ~= Reason.Blocked and plain ~= Reason.DefenderOnline)
		expect.eq(online, plain, "online target")
		expect.eq(blocked, plain, "blocked target")
		expect.eq(RaidRules.publicRefusal(online), RaidRules.publicRefusal(plain))
	end
	expect.eq(
		select(2, start(raider, snapshot, { defenderOnline = true })),
		Reason.DefenderOnline,
		"otherwise still named"
	)
end

tests["the rebirth gate blocks only on a step this player still owes"] = function()
	local function rec(state: string): any
		return { raidId = "r", state = state }
	end
	local def: Types.EscrowOpenIndex = { r = { role = "Defender", createdAt = NOW } }
	local rai: Types.EscrowOpenIndex = { r = { role = "Raider", createdAt = NOW } }
	local function blocks(index: Types.EscrowOpenIndex, records: any, now: number): boolean
		local blocking = Escrow.rebirthBlockers(index, records, now, 900)
		return #blocking > 0
	end
	expect.truthy(blocks(def, { r = rec("Pending") }, NOW), "defender, Pending: their debit is owed")
	expect.falsy(blocks(def, { r = rec("Debited") }, NOW), "defender, Debited: waiting on the raider only")
	expect.truthy(blocks(rai, { r = rec("Debited") }, NOW), "raider, Debited: their credit is owed")
	expect.falsy(blocks(rai, { r = rec("Pending") }, NOW), "raider, Pending: the debit is the defender's")
	expect.falsy(blocks(def, { r = rec("Committed") }, NOW), "terminal")
	expect.falsy(blocks(def, { r = rec("Voided") }, NOW), "terminal")
	expect.truthy(blocks(def, {}, NOW + 100), "no record yet, young entry: may be mid-create")
	expect.falsy(blocks(def, {}, NOW + 5000), "no record, stale entry")
	local odd: any = { r = { role = "Observer", createdAt = NOW } }
	expect.truthy(blocks(odd, { r = rec("Pending") }, NOW), "unknown role with an open record blocks")
	expect.falsy(blocks(odd, { r = rec("Committed") }, NOW), "unknown role, settled record: ignored")
	local blocking, ignored = Escrow.rebirthBlockers(rai, { r = rec("Pending") }, NOW, 900)
	expect.eq(#blocking, 0)
	expect.eq(ignored[1], "r", "an ignored entry is named for the warn log")
	expect.eq(#Escrow.rebirthBlockers(nil, {}, NOW, 900), 0, "no index")
end

return tests
