--!strict
--[[
	RaidService (owner: raid agent)

	Runs raids: live steals between players in this server (P0.5), and later async raids into
	pocket dens rebuilt from snapshots (Phase 1).

	Live stealing (decisions D-002, D-003, D-014, D-015, D-031, D-034). The server decides
	everything; the rules are pure functions in Shared/RaidRules.luau and this file only feeds them
	server state.
	  Grab    Every pad has a "StealPrompt" ProximityPrompt. Holding it asks for a grab; the
	          server times the hold itself (Config.LiveRaid.grabHoldSeconds) and re-checks
	          RaidRules.canGrabLive 10 times a second: kill switch (Escrow.canStartTransfer, the
	          only Config.Flags read), not your den, owner online and loaded, one carry at a time,
	          live protection, the pair limit, the post-loss safety window (and no other carry
	          from that den under way), range to the server pad part. The critter is the one the
	          owner's PROFILE has on that pad; models and attributes never decide it. The owner
	          gets BeingRaidedLive when the hold completes.
	          The protection base (D-034) is Economy.denRate of the owner's profile when the hold
	          is accepted, before anything could tip the owner off; it rides with the hold and the
	          carry into every transferLive attempt.
	  Loss    When a live loss lands (Committed with the critter in the raider's profile, or given
	          up while InFlight, since recovery may still land it) the den's lastLiveLossAt is set
	          (server memory, keyed by owner userId, cleared when the owner leaves or the stand-in
	          is removed). Display-only den attributes LiveProtected and LiveGrabReadyAt
	          (workspace:GetServerTimeNow()) follow it, the owner's profile and the UTC day; prompts
	          on a den that would refuse every grab are hidden.
	  Carry   Walk speed = base * RaidRules.carrySpeedMultiplier(weight), set by the server, with
	          a placeholder over the raider's head. The critter is locked in IncomeService
	          (setCritterLock) so it is not drawn on its pad and the owner cannot move it.
	          Display-only Player attributes CarryingUid / CarryingSpecies ("" when not carrying).
	  Tag     The owner within Config.LiveRaid.tagRange studs (X/Z) of the carrier (server
	          positions, checked 10 times a second) makes them drop it. No remote: proximity is
	          the trigger.
	  Drop    Tagged, out of movement budget (RaidRules.carryStep), too high, skipped the street,
	          died, left, or the owner left: the lock clears and the critter is drawn on its pad
	          again. No profile is ever written.
	  Escape  The carrier is inside their OWN den -> EscrowService.transferLive on its own thread
	          with server-tracked arguments (glowRequested 0, D-015; liveBaseRate, D-034).
	          "InFlight" is retried with the identical arguments after 2, 5 and 10 s (never past
	          20 s); then the lock clears and both dens are refreshed.
	  Revenge (P1.9b) A grab on the den of the player's active live revenge target
	          (MatchmakingService.getLiveRevenge: server state only, re-verified each call) is a
	          revenge transfer: the kill switch also needs `asyncRaids`, everything else is the
	          same live steal (Lockdown still blocks, D-013; live loss rules unchanged). Re-read
	          at the escape (RaidRules.liveRevengeAtEscape); transferLive gets isRevenge true only
	          if that revenge is still active then, else the carry escapes as a plain live steal.
	          Nothing here spends the token; a dropped carry never reaches escrow at all.
	  End     Every carry ends with Net.Pushes.RaidEnded to the raider (decision D-020):
	            raidId ""             dropped before the escape; escaped = false
	            raidId, escaped true  Committed, and the critter is in the raider's profile
	            raidId, escaped false NOT confirmed: Refused (nothing moved), Committed with
	                                  nothing stolen (D-033: the den became live-protected
	                                  before the debit), or still InFlight after the last retry. In
	                                  the InFlight case recovery may still commit it later; the
	                                  raider's DenChanged/Inventory shows the truth when it lands.

	  Lockdown (Raid/Lockdown.luau): Net.Requests.Lockdown, entry block, 45 s with cooldown
	  Studio only: Raid/TestHook.luau seeds a stand-in den for single-client tests (D-010)

	Gear (P2.10): Raid/Gear.luau runs UseGear / GetGear. Here a carry's walk speed and movement
	budget follow the carrier's speed coil (Gear.speeds) and the owner's tag range follows smoke
	(Gear.liveTagRange); Lockdown honours lockpick passes. Grapple and lockpick never run while
	carrying, so a carry's budget and street checks never see a server move from gear.

	Onboarding (P2.6r, D-063, D-064):
	  New-player shield  RaidRules.canGrabLive refuses a den whose owner first joined less than
	          Config.Protection.newPlayerLiveShieldSeconds ago (NewPlayerShield); its prompts hide and
	          the den shows NewPlayerShieldUntil (server time, display only).
	  Tutorial den  Raid/TutorialDen.luau: the guided first steal from a server-owned den in front
	          of the player's own, carried home under the live carry rules, granted by
	          IncomeService.grantTutorialCritter (no Escrow). A tutorial carry counts as carrying here.
	  Reporting  Raid/RaidEvents.luau: raid_started / raid_ended / revenge_started analytics, and
	          after a live escape that moved the critter (or a credited async escape) the successful
	          raid count and NotificationService.onSuccessfulRaid. The carried critter is drawn by
	          Raid/CarryProp.luau (CritterView: tier and mutation look).

	Async raids (P1.3a): Raid/AsyncRaid.luau runs StartRaid, pocket dens (Raid/Pocket.luau), traps,
	guards, the timer, grabs and GetRaidLog. An escape ends in RaidService.onAsyncEscape below,
	which hands it to EscrowService.transferAsync (P1.3b).

	Server API:
	  requestGrab(player, plot, padIndex) -> (ok, reason?)  start a server-timed grab hold
	  cancelGrab(player)                                     stop a hold (prompt released)
	  isCarrying(player) -> boolean
	  onAsyncEscape(escape) -> EscapeOutcome                 an async raider reached the gate carrying

	TODO (Phase 1):
	  [x] P1.3b: onAsyncEscape -> EscrowService.transferAsync (its debit writes the defender's
	      shield, revenge token, pair count and log)
	  [x] P1.3e: the raider side (Outgoing log, pair count, revenge token) is written by the escrow
	      credit (P1.3d); onAsyncEscape passes run.revengeRaidId as the 7th argument
	  [x] P1.4b: replay frames (positions at 5 Hz + events), saved by ReplayStore, served by
	      GetReplay to the raider and the defender only
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local CritterCatalog = require(Shared.CritterCatalog)
local Economy = require(Shared.Economy)
local Escrow = require(Shared.Escrow)
local Net = require(Shared.Net)
local Plots = require(Shared.Plots)
local RaidRules = require(Shared.RaidRules)
local MoveWatch = require(Shared.MoveWatch)
local Types = require(Shared.Types)
local WorldKit = require(Shared.WorldKit)
local StudioFlags = require(script.Parent.Parent.StudioFlags)
local DataService = require(script.Parent.DataService)
local EscrowService = require(script.Parent.EscrowService)
local DenWorldService = require(script.Parent.DenWorldService) :: any
local IncomeService = require(script.Parent.IncomeService) :: any
local CarryProp = require(script.Parent.Parent.Raid.CarryProp)
local RaidEvents = require(script.Parent.Parent.Raid.RaidEvents)
local TutorialDen = require(script.Parent.Parent.Raid.TutorialDen)
local MatchmakingService = require(script.Parent.MatchmakingService) :: any
local RaidFolder = script.Parent.Parent.Raid
local Lockdown = require(RaidFolder.Lockdown)
local AsyncRaid = require(RaidFolder.AsyncRaid)
local Gear = require(RaidFolder.Gear)
local ReplayStore = require(RaidFolder.ReplayStore)

type PlayerProfile = Types.PlayerProfile
type Critter = Types.Critter

-- A Studio-only fake den owner (TestHook, decision D-010). Never set in a live server.
export type StandIn = {
	userId: number, -- negative, so never a real player
	profile: PlayerProfile, -- used until DataService holds a profile for userId
	root: BasePart?, -- where the stand-in owner stands (tags like a real owner)
	redraw: () -> (), -- draws its pad critters (IncomeService only draws real players' dens)
}

-- liveBaseRate: Economy.denRate of the owner's den when the hold was accepted (decision D-034).
type Hold = { plot: number, padIndex: number, critterUid: string, startedAt: number, liveBaseRate: number }
type Carry = {
	defenderUserId: number,
	liveBaseRate: number, -- from the hold; passed unchanged to every transferLive attempt
	revengeRaidId: string?, -- the live revenge token this carry started under (P1.9b); nil = plain
	plot: number,
	padIndex: number,
	critterUid: string,
	speciesId: string,
	walkSpeed: number,
	lastPos: Vector3,
	lastAt: number,
	budget: number, -- RaidRules movement budget left
	floorY: number, -- top of the den floor, for the carry height check
	wasInsideDefenderDen: boolean,
	crossedStreet: boolean,
	prop: Instance, -- CarryProp: the critter over the carrier's head
	startedAt: number?, -- os.clock() once the carry started (raid_started logged), for raid_ended
}

local LIVE_GLOW = 0 -- Phase 0 live steals take the critter only (decision D-015)
local HOLD_GRACE = 0.25 -- the prompt asks for a little longer than the server needs
local PROMPT_DISTANCE = 8 -- client-side prompt range; the server checks Config.LiveRaid.grabRange
local CARRY_TICK = 0.1
local PROMPT_TICK = 0.5
-- Seconds between transferLive attempts on "InFlight". EscrowService's sweep may void a Pending
-- record with no debit once its first retry delay (30 s) passes, so every retry must start well
-- inside that: none starts later than ESCAPE_RETRY_WINDOW after the first call. After that,
-- recovery settles the raid.
local ESCAPE_RETRY_DELAYS = { 2, 5, 10 }
local ESCAPE_RETRY_WINDOW = 20
local LIMIT_WINDOW_SECONDS = 10

local RaidService = {}

local holds: { [Player]: Hold } = {}
-- Every player's server-sampled movement, for the grab approach check (MoveWatch).
local moves: { [Player]: { watch: MoveWatch.Watch, root: BasePart } } = {}
local carries: { [Player]: Carry } = {}
-- "<ownerUserId>:<uid>" -> who holds it, while carried or in escrow. Also counts steals in
-- flight from the owner's den (any at all refuses a grab: PostLossSafety) and toward the pair limit.
local locked: { [string]: { owner: number, raider: number } } = {}
-- Owner userId -> when their den last lost a critter to a live steal (decision D-031): `at` in unix
-- seconds WITH the fraction (os.time()'s clock, which canGrabLive's whole-second `now` is compared
-- against, so grabs reopen no earlier than the LiveGrabReadyAt countdown ends), and `serverAt` on
-- workspace:GetServerTimeNow() for LiveGrabReadyAt. Server memory only, never persisted; cleared
-- when the owner leaves.
local lastLoss: { [number]: { at: number, serverAt: number } } = {}
-- What each den's LiveProtected / LiveGrabReadyAt attributes show (written on change only).
local shownDen: { [number]: { protected: boolean?, readyAt: number?, shieldUntil: number? } } = {}
local prompts: { [BasePart]: ProximityPrompt } = {}
local windows: { [Player]: { start: number, count: number } } = {}
local standIns: { [number]: StandIn } = {} -- plot -> stand-in; stays empty outside Studio
local beingRaided: RemoteEvent
local raidEnded: RemoteEvent
local started = false
local lastEscape: string? = nil -- the last escape's outcome line, for the Studio status only

local function debugLog(message: string)
	if RunService:IsStudio() then
		print(`[RaidService] {message}`)
	end
end

local function lockKey(userId: number, uid: string): string
	return `{userId}:{uid}`
end

local function isLocked(userId: number, uid: string): boolean
	return locked[lockKey(userId, uid)] ~= nil
end

-- Steals in flight against this owner, and between this raider and this owner.
local function inFlight(ownerUserId: number, raiderUserId: number): (number, number)
	local forOwner, forPair = 0, 0
	for _, lock in locked do
		if lock.owner == ownerUserId then
			forOwner += 1
			if lock.raider == raiderUserId then
				forPair += 1
			end
		end
	end
	return forOwner, forPair
end

local function allowGrab(player: Player): boolean
	local now = os.clock()
	local window = windows[player]
	if not window or now - window.start >= LIMIT_WINDOW_SECONDS then
		window = { start = now, count = 0 }
		windows[player] = window
	end
	window.count += 1
	return window.count <= Net.Limits.GrabCritter
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- The live root part of a player's character, or nil when dead or not spawned.
local function rootOf(player: Player): BasePart?
	local humanoid = humanoidOf(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Who owns a den: userId, their loaded profile, and their root part.
local function ownerOf(plot: number): (number?, PlayerProfile?, BasePart?)
	local standIn = standIns[plot]
	if standIn then
		local root = if standIn.root and standIn.root.Parent then standIn.root else nil
		return standIn.userId, DataService.getProfile(standIn.userId) or standIn.profile, root
	end
	local owner = DenWorldService.getOwner(plot)
	if not owner then
		return nil, nil, nil
	end
	return owner.UserId, DataService.getProfile(owner.UserId), rootOf(owner)
end

-- Studio stand-ins only: their escrow may run only while the whole server keeps profiles and
-- escrow in memory (decision D-019). Real players are never stand-ins.
local function standInEscrowBlocked(userId: number): boolean
	for _, standIn in standIns do
		if standIn.userId == userId then
			return DataService.persistence() ~= "Memory"
		end
	end
	return false
end

local function refreshUser(userId: number)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		IncomeService.refresh(player)
	end
	for _, standIn in standIns do
		if standIn.userId == userId then
			standIn.redraw()
		end
	end
end

-- The den this user owns in this server (a stand-in counts), or nil.
local function denOf(userId: number): number?
	for plot = 1, Plots.Layout.plotCount do
		if ownerOf(plot) == userId then
			return plot
		end
	end
	return nil
end

-- Display only (D-031): LiveProtected and LiveGrabReadyAt follow the den's current owner, their
-- profile and the UTC day. Runs every PROMPT_TICK, and at once when a loss lands or a den is
-- assigned. The server never reads them back.
local function refreshDen(plot: number)
	local ownerUserId, ownerProfile = ownerOf(plot)
	local protected = if ownerProfile then RaidRules.liveProtected(ownerProfile, os.time()) else nil
	local loss = if ownerUserId then lastLoss[ownerUserId] else nil
	local readyAt = if loss then RaidRules.liveGrabReadyAt(loss.serverAt) else nil
	-- Pads shown (and usable, through Economy.usablePadCount) follow the owner's den level (P2.3).
	DenWorldService.setShownPads(plot, WorldKit.shownPads(if ownerProfile then ownerProfile.denLevel else 1))
	-- The new-player shield (D-063) on the server clock, whole seconds; absent once it is over.
	local shieldLeft = if ownerProfile then RaidRules.newPlayerShieldUntil(ownerProfile) - os.time() else 0
	local shieldUntil = if shieldLeft > 0 then math.ceil(workspace:GetServerTimeNow() + shieldLeft) else nil
	local shown = shownDen[plot]
	if
		not shown
		or shown.protected ~= protected
		or shown.readyAt ~= readyAt
		or (shown.shieldUntil == nil) ~= (shieldUntil == nil)
		or (shown.shieldUntil and shieldUntil and math.abs(shown.shieldUntil - shieldUntil) > 1)
	then
		shownDen[plot] = { protected = protected, readyAt = readyAt, shieldUntil = shieldUntil }
		local model = DenWorldService.getModel(plot)
		model:SetAttribute("LiveProtected", protected)
		model:SetAttribute("LiveGrabReadyAt", readyAt)
		model:SetAttribute("NewPlayerShieldUntil", shieldUntil)
	end
end

local function refreshDens()
	for plot = 1, Plots.Layout.plotCount do
		refreshDen(plot)
	end
end

-- A live loss landed (or may still land through recovery) on this owner's den: start the
-- post-loss safety window. An owner who already left has no den here to protect.
local function recordLoss(defenderUserId: number)
	local plot = denOf(defenderUserId)
	if plot then
		local at = DateTime.now().UnixTimestampMillis / 1000
		lastLoss[defenderUserId] = { at = at, serverAt = workspace:GetServerTimeNow() }
		refreshDen(plot)
	end
end

local lockdownActive = Lockdown.isActive
local lockdownBlocks = Lockdown.blocks

-- Grab --------------------------------------------------------------------------------------------

-- The kill switch (decision D-002). The only place this service reads Config.Flags. A revenge
-- also needs `asyncRaids`.
local function liveAllowed(isRevenge: boolean): boolean
	return (Escrow.canStartTransfer(StudioFlags.killSwitches(), "Live", isRevenge))
end

-- The player's active live revenge (P1.9b), from MatchmakingService's server state only. An error
-- reads as none: the grab is then a plain live steal, which needs no more than a revenge.
local function liveRevengeOf(player: Player): RaidRules.LiveRevenge?
	local ok, revenge = pcall(MatchmakingService.getLiveRevenge, player)
	if not ok then
		warn(`[RaidService] getLiveRevenge failed for {player.Name}: {revenge}`)
		return nil
	end
	return revenge
end

-- Also returns the revenge token's raidId when this grab is a revenge on the den's owner.
-- Samples the player's root part into MoveWatch. A new root part (respawn) starts a fresh watch.
local function sampleMove(player: Player)
	local root = rootOf(player)
	if not root then
		-- The root is briefly missing (respawn, streaming): keep the old watch. A later, new root does
		-- not inherit it (see below); the same root coming back is compared with its last position.
		return
	end
	local now = os.clock()
	local pos = root.Position
	local entry = moves[player]
	if entry == nil or entry.root ~= root then
		-- A new root that has not been through placement (RaidService.characterPlaced replaces this
		-- entry with the server-anchored watch): its position is the client's, so no grab is allowed
		-- from it at all. The block lifts only when placement builds the real watch (fail closed).
		local watch = MoveWatch.new(pos.X, pos.Z, now)
		MoveWatch.block(watch, math.huge)
		moves[player] = { watch = watch, root = root }
		return
	end
	MoveWatch.step(entry.watch, pos.X, pos.Z, now)
end

-- The server moves this player (grapple, pocket entry or exit): the client's own leg up to now is
-- sampled and charged first, then the watch shifts by exactly what the server moved (the Lockdown
-- pattern), so a server move never launders a teleport the client made before it.
function RaidService.serverMove(player: Player, move: () -> ())
	sampleMove(player)
	local root = rootOf(player)
	local before = if root then root.Position else nil
	move()
	local entry = moves[player]
	if entry and root and before and entry.root == root then
		local after = root.Position
		MoveWatch.shift(entry.watch, after.X - before.X, after.Z - before.Z)
	end
end

-- DenWorldService just put a new character at the den spawn (server placement): anchor a fresh
-- watch there, blocked for the spawn grace. Samples after this are charged to the client.
function RaidService.characterPlaced(player: Player)
	local root = rootOf(player)
	if not root then
		return
	end
	local now = os.clock()
	local watch = MoveWatch.new(root.Position.X, root.Position.Z, now)
	MoveWatch.block(watch, now + Config.LiveRaid.spawnGraceSeconds)
	moves[player] = { watch = watch, root = root }
end

-- The server placed this player at their den (plot assignment, after the move): the watch
-- follows without a charge. Only used where the move already happened.
function RaidService.serverMoved(player: Player)
	local entry = moves[player]
	local root = rootOf(player)
	if entry and root and entry.root == root then
		MoveWatch.rebase(entry.watch, root.Position.X, root.Position.Z, os.clock())
	end
end

local function sampleMoves()
	for _, player in Players:GetPlayers() do
		sampleMove(player)
	end
end

local function checkGrab(player: Player, plot: number, padIndex: number): (boolean, string?, Critter?, string?)
	local ownerUserId, ownerProfile = ownerOf(plot)
	local revengeRaidId = RaidRules.liveRevengeAgainst(liveRevengeOf(player), ownerUserId)
	local pad = DenWorldService.getPads(plot)[padIndex]
	local root = rootOf(player)
	local forOwner, forPair = 0, 0
	if ownerUserId then
		forOwner, forPair = inFlight(ownerUserId, player.UserId)
	end
	local ok, reason, critter = RaidRules.canGrabLive({
		flagsAllow = liveAllowed(revengeRaidId ~= nil),
		raiderUserId = player.UserId,
		raiderReady = DenWorldService.getPlot(player) ~= nil and DataService.getProfile(player.UserId) ~= nil,
		ownerUserId = ownerUserId,
		ownerProfile = ownerProfile,
		lockdownBlocked = lockdownBlocks(player, plot),
		padIndex = padIndex,
		carrying = carries[player] ~= nil or TutorialDen.isCarrying(player),
		isLocked = function(uid: string): boolean
			return ownerUserId ~= nil and isLocked(ownerUserId, uid)
		end,
		inFlightForOwner = forOwner,
		inFlightForPair = forPair,
		lastLiveLossAt = if ownerUserId and lastLoss[ownerUserId] then lastLoss[ownerUserId].at else nil,
		distance = if pad and root then (root.Position - pad.Position).Magnitude else math.huge,
		recentJump = if moves[player] then MoveWatch.recentJump(moves[player].watch, os.clock()) else false,
		now = os.time(),
	})
	return ok, reason, critter, if ok then revengeRaidId else nil
end

-- Removes the pad's critter model (drawn by IncomeService) while it is carried. Found by where it
-- sits over the server pad part, never by its attributes. IncomeService redraws it on refresh
-- once the lock clears.
local function hidePadModel(plot: number, padIndex: number)
	local pad = DenWorldService.getPads(plot)[padIndex]
	local folder = DenWorldService.getContents(plot):FindFirstChild("Critters")
	if not (pad and folder) then
		return
	end
	local half = pad.Size.X / 2
	for _, model in folder:GetChildren() do
		local primary = if model:IsA("Model") then model.PrimaryPart else nil
		if primary then
			local offset = primary.Position - pad.Position
			if math.abs(offset.X) <= half and math.abs(offset.Z) <= half then
				model:Destroy()
			end
		end
	end
end

local function sendEnded(player: Player, raidId: string, escaped: boolean, speciesId: string)
	if player.Parent ~= nil then
		local payload: Net.RaidEnd = { raidId = raidId, escaped = escaped, speciesId = speciesId, glow = LIVE_GLOW }
		raidEnded:FireClient(player, payload)
	end
end

-- Ends the carry on the raider's side: placeholder, speed and display attributes.
local function clearCarrier(player: Player, carry: Carry)
	carries[player] = nil
	carry.prop:Destroy()
	player:SetAttribute("CarryingUid", "")
	player:SetAttribute("CarryingSpecies", "")
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed
	end
end

-- The critter goes back to its pad. Nothing was ever written to a profile, so this only clears
-- the lock and redraws the owner's den. The lock is cleared first so nothing below can strand it.
local function drop(player: Player, carry: Carry, why: string)
	locked[lockKey(carry.defenderUserId, carry.critterUid)] = nil
	carries[player] = nil
	local ok, err = pcall(function()
		clearCarrier(player, carry)
		refreshUser(carry.defenderUserId)
		sendEnded(player, "", false, carry.speciesId)
		if carry.startedAt then
			RaidEvents.liveEnded(player, false, carry.speciesId, os.clock() - carry.startedAt)
		end
	end)
	if not ok then
		warn(`[RaidService] cleanup after a drop failed: {err}`)
	end
	debugLog(`{player.Name} dropped {carry.speciesId} ({why}); back on den {carry.plot} pad {carry.padIndex}`)
end

local function startCarry(
	player: Player,
	plot: number,
	padIndex: number,
	critter: Critter,
	revengeRaidId: string?,
	liveBaseRate: number
)
	local ownerUserId, ownerProfile = ownerOf(plot)
	local species = CritterCatalog.get(critter.speciesId)
	local root = rootOf(player)
	local humanoid = humanoidOf(player)
	local floor = DenWorldService.getModel(plot).PrimaryPart
	if not (ownerUserId and species and root and humanoid and floor) then
		return
	end
	-- Everything that can fail before the lock is taken happens first: a broken prop can never
	-- leave a critter locked.
	local prop = CarryProp.attach(root, species, critter.mutation)
	local walkSpeed = RaidRules.carryWalkSpeed(StarterPlayer.CharacterWalkSpeed, species.weight)
	local carry: Carry = {
		defenderUserId = ownerUserId,
		liveBaseRate = liveBaseRate,
		revengeRaidId = revengeRaidId,
		plot = plot,
		padIndex = padIndex,
		critterUid = critter.uid,
		speciesId = species.id,
		walkSpeed = walkSpeed,
		lastPos = root.Position,
		lastAt = os.clock(),
		budget = RaidRules.carryStartBudget(),
		floorY = floor.Position.Y + floor.Size.Y / 2,
		wasInsideDefenderDen = DenWorldService.isInsideDen(plot, root.Position),
		crossedStreet = false,
		prop = prop,
	}
	locked[lockKey(ownerUserId, critter.uid)] = { owner = ownerUserId, raider = player.UserId }
	carries[player] = carry
	local ok, err = pcall(function()
		humanoid.WalkSpeed = walkSpeed
		player:SetAttribute("CarryingUid", critter.uid)
		player:SetAttribute("CarryingSpecies", species.id)
		hidePadModel(plot, padIndex)
		refreshUser(ownerUserId)
		local owner = Players:GetPlayerByUserId(ownerUserId)
		if owner then
			beingRaided:FireClient(owner, player.UserId)
		end
	end)
	if not ok then
		warn(`[RaidService] could not start a carry: {err}`)
		drop(player, carry, "start failed")
		return
	end
	carry.startedAt = os.clock()
	RaidEvents.liveStarted(player, ownerProfile, revengeRaidId) -- never yields or throws
	local tag = if revengeRaidId then ` (revenge {revengeRaidId})` else ""
	debugLog(`{player.Name} grabbed {species.id} from den {plot} pad {padIndex}{tag}`)
end

function RaidService.requestGrab(player: Player, plot: any, padIndex: any): (boolean, string?)
	if not allowGrab(player) then
		return false, "RateLimited"
	end
	if type(plot) ~= "number" or type(padIndex) ~= "number" or plot % 1 ~= 0 or padIndex % 1 ~= 0 then
		return false, "BadRequest"
	end
	if plot < 1 or plot > Plots.Layout.plotCount then
		return false, "BadRequest"
	end
	sampleMove(player) -- a teleport since the last tick counts before this grab is judged
	local ok, reason, critter = checkGrab(player, plot, padIndex)
	local _, ownerProfile = ownerOf(plot)
	if not ok or not critter or not ownerProfile then
		debugLog(`grab refused for {player.Name} (den {plot} pad {padIndex}): {reason}`)
		return false, reason or RaidRules.Reason.OwnerNotReady
	end
	-- D-034: the base is measured here, at the first server event of the grab. The owner gets no
	-- signal before the hold completes, so they cannot shrink the den first.
	holds[player] = {
		plot = plot,
		padIndex = padIndex,
		critterUid = critter.uid,
		startedAt = os.clock(),
		liveBaseRate = Economy.denRate(ownerProfile),
	}
	return true, nil
end

function RaidService.cancelGrab(player: Player)
	holds[player] = nil
end

-- Sample-then-check, like the grab path: did this player's movement jump (a teleport, not a walk)
-- lately? The current position is charged first, so a teleport made since the last 10 Hz sample
-- counts. EventService refuses wisp pickups to a player who did (and when this call errors).
-- false when nothing is sampled for them.
function RaidService.recentJump(player: Player): boolean
	sampleMove(player)
	local entry = moves[player]
	return entry ~= nil and MoveWatch.recentJump(entry.watch, os.clock())
end

function RaidService.isCarrying(player: Player): boolean
	return carries[player] ~= nil or TutorialDen.isCarrying(player)
end

-- Called every frame: a hold completes on the server's clock, with every check passing the
-- whole time (range included).
local function stepHolds()
	for player, hold in holds do
		local ok, reason, critter, revengeRaidId = checkGrab(player, hold.plot, hold.padIndex)
		if not ok or not critter or critter.uid ~= hold.critterUid then
			holds[player] = nil
			debugLog(`grab hold cancelled for {player.Name}: {reason or "critter changed"}`)
		elseif RaidRules.grabHoldDone(hold.startedAt, os.clock()) then
			holds[player] = nil
			startCarry(player, hold.plot, hold.padIndex, critter, revengeRaidId, hold.liveBaseRate)
		end
	end
end

-- Carry, drop, escape -----------------------------------------------------------------------------

-- After a Committed transferLive: is the critter now the raider's? When the raider's profile is
-- gone (they left), it is enough that the owner's profile no longer has it.
local function stolen(raiderUserId: number, defenderUserId: number, critterUid: string): boolean
	local raiderProfile = DataService.getProfile(raiderUserId)
	if raiderProfile then
		return raiderProfile.critters[critterUid] ~= nil
	end
	local defenderProfile = DataService.getProfile(defenderUserId)
	return not (defenderProfile and defenderProfile.critters[critterUid] ~= nil)
end

local function escape(player: Player, carry: Carry)
	carries[player] = nil
	local cleared, clearError = pcall(clearCarrier, player, carry)
	if not cleared then
		warn(`[RaidService] carrier cleanup failed on escape: {clearError}`)
	end
	-- Fixed for every attempt: transferLive may only be retried with identical arguments.
	local raidId = HttpService:GenerateGUID(false)
	local raiderUserId = player.UserId
	local defenderUserId = carry.defenderUserId
	local critterUid = carry.critterUid
	local speciesId = carry.speciesId
	local liveBaseRate = carry.liveBaseRate
	-- P1.9b: still a revenge only if the revenge the carry started under is active now.
	local revengeRaidId = RaidRules.liveRevengeAtEscape(carry.revengeRaidId, liveRevengeOf(player), defenderUserId)
	local isRevenge = revengeRaidId ~= nil
	local tag = if revengeRaidId then ` as revenge {revengeRaidId}` else ""
	debugLog(`{player.Name} escaped with {carry.speciesId}; raid {raidId}{tag} handed to EscrowService`)
	task.spawn(function()
		local status, reason = "InFlight", nil
		local attempts = #ESCAPE_RETRY_DELAYS + 1
		if standInEscrowBlocked(defenderUserId) then
			status, reason, attempts = "Refused", "test escape needs Memory persistence; transferLive not called", 0
		end
		local firstCallAt = os.clock()
		for attempt = 1, attempts do
			local ok, s, r = pcall(
				EscrowService.transferLive,
				raidId,
				raiderUserId,
				defenderUserId,
				critterUid,
				LIVE_GLOW,
				isRevenge,
				liveBaseRate
			)
			status, reason = if ok then s else "InFlight", if ok then r else tostring(s)
			local delay = ESCAPE_RETRY_DELAYS[attempt]
			if status ~= "InFlight" or not delay or os.clock() - firstCallAt + delay > ESCAPE_RETRY_WINDOW then
				break
			end
			task.wait(delay)
		end
		local line = `raid {raidId}{tag}: transferLive {status}{if reason then ` ({reason})` else ""}`
		local escaped = false
		-- Before the lock clears, so no grab slips in between (D-031); guarded so it can never
		-- strand the lock. Given up InFlight counts as a loss too: recovery may still land it.
		local judged, judgeError = pcall(function()
			escaped = status == "Committed" and stolen(raiderUserId, defenderUserId, critterUid)
			if status == "Committed" and not escaped then
				-- D-033: the den became live-protected before the debit, so it committed empty.
				warn(`[RaidService] raid {raidId} committed but stole nothing: {critterUid} is not the raider's`)
			end
			if escaped or status == "InFlight" then
				recordLoss(defenderUserId)
			end
		end)
		if not judged then
			warn(`[RaidService] raid {raidId}: could not record the outcome: {judgeError}`)
		end
		if status == "InFlight" then
			warn(`[RaidService] raid {raidId}: gave up retrying while InFlight; EscrowService recovery settles it`)
		end
		-- Committed: the critter is the raider's. Refused: nothing moved, it is back on its pad.
		-- Still InFlight: EscrowService recovery finishes it; the profiles show the truth.
		locked[lockKey(defenderUserId, critterUid)] = nil
		local refreshed, refreshError = pcall(function()
			refreshUser(raiderUserId)
			refreshUser(defenderUserId)
		end)
		if not refreshed then
			warn(`[RaidService] refresh after raid {raidId} failed: {refreshError}`)
		end
		lastEscape = `{line}, escaped {escaped}` -- Studio status only
		if status == "Committed" then
			debugLog(line)
		else
			warn(`[RaidService] {line}`)
		end
		-- The raider hears first: nothing below (analytics, data's count) may delay or lose it.
		pcall(sendEnded, player, raidId, escaped, speciesId)
		if carry.startedAt then
			RaidEvents.liveEnded(player, escaped, speciesId, os.clock() - carry.startedAt)
		end
		if escaped then
			RaidEvents.succeeded(raiderUserId, raidId, isRevenge) -- the count and the opt-in prompt (P2.7)
		end
	end)
end

local function stepCarry(player: Player, carry: Carry)
	local root = rootOf(player)
	if player.Parent == nil or not root then
		drop(player, carry, "raider gone")
		return
	end
	local ownerUserId, ownerProfile, ownerRoot = ownerOf(carry.plot)
	local critter = if ownerProfile then ownerProfile.critters[carry.critterUid] else nil
	if ownerUserId ~= carry.defenderUserId or not critter or critter.placement ~= "Pad" then
		drop(player, carry, "owner gone")
		return
	end
	local now = os.clock()
	local pos = root.Position
	local delta = pos - carry.lastPos
	local myPlot = DenWorldService.getPlot(player)
	local insideDefenderDen = DenWorldService.isInsideDen(carry.plot, pos)
	-- Gear (P2.10): a speed coil raises the set speed and the budget's allowance (until its grace
	-- ends); smoke shrinks the owner's tag range.
	local setSpeed, allowedSpeed = Gear.speeds(player, carry.walkSpeed, true)
	local humanoid = humanoidOf(player)
	if humanoid and humanoid.WalkSpeed ~= setSpeed then
		humanoid.WalkSpeed = setSpeed
	end
	local ownerGap = if ownerRoot then ownerRoot.Position - pos else nil
	local outcome, budget, crossedStreet = RaidRules.carryStep({
		moved = Vector3.new(delta.X, 0, delta.Z).Magnitude,
		dt = now - carry.lastAt,
		walkSpeed = allowedSpeed,
		budget = carry.budget,
		height = pos.Y - carry.floorY,
		insideOwnDen = myPlot ~= nil and DenWorldService.isInsideDen(myPlot, pos),
		wasInsideDefenderDen = carry.wasInsideDefenderDen,
		insideDefenderDen = insideDefenderDen,
		crossedStreet = carry.crossedStreet,
		lockdownActive = lockdownActive(carry.plot),
		ownerDistance = if ownerGap then Vector3.new(ownerGap.X, 0, ownerGap.Z).Magnitude else nil,
		tagRange = Gear.liveTagRange(pos),
	})
	carry.lastPos, carry.lastAt, carry.wasInsideDefenderDen = pos, now, insideDefenderDen
	carry.budget, carry.crossedStreet = budget, crossedStreet
	if outcome == "Escape" then
		escape(player, carry)
	elseif outcome ~= "Continue" then
		drop(player, carry, outcome)
	end
end

-- Each carry runs on its own: one failing carry is dropped (its lock cleared) and the rest go on.
local function stepCarries()
	for player, carry in carries do
		local ok, err = pcall(stepCarry, player, carry)
		if not ok then
			warn(`[RaidService] carry step failed for {player.Name}: {err}`)
			if carries[player] == carry then
				drop(player, carry, "error")
			end
		end
	end
end

-- Async escape ------------------------------------------------------------------------------------

--[[
	An async raider reached the pocket's gate carrying a critter (P1.3b). Everything in `run` is
	server-tracked (AsyncRaid). The loot moves through EscrowService.transferAsync only, never a
	profile write here. It yields (seconds, about 2 min at worst); AsyncRaid calls this on its own
	thread, then releases the raid lock and pushes RaidEnded with the outcome.
	  Committed  the raider's profile holds the result: its appliedTransfers entry, which may be
	             Glow only (the critter left its pad, or the den hit its daily loss cap)
	  InFlight   the defender is online in another server (or a write is unconfirmed): recovery
	             finishes it without us and pushes the raider's DenChanged. "On its way"
	  Refused    nothing moved
	The escrow debit itself writes the defender's shield, revenge token, pair count and log
	(Escrow.debitDefender -> RaidRules.recordIncoming). The pool gets the new shield here.
]]
function RaidService.onAsyncEscape(run: AsyncRaid.Escape): RaidRules.EscapeOutcome
	local ok, status, reason = pcall(
		EscrowService.transferAsync,
		run.raidId,
		run.raiderUserId,
		run.defenderUserId,
		run.critterUid,
		run.glowRequested,
		run.isRevenge,
		run.revengeRaidId
	)
	if not ok then
		-- transferAsync catches its own errors, so this is unexpected: the raider's Open_ index
		-- lets recovery finish anything written. Claim neither way.
		status, reason = "InFlight", status
	end
	local profile = DataService.getProfile(run.raiderUserId)
	local credit = if profile then profile.appliedTransfers[run.raidId] else nil
	local now = os.time()
	local outcome = RaidRules.asyncEscapeOutcome(status, credit, run.speciesId, run.glowRequested, now)
	if outcome.shieldUntil > 0 then
		pcall(MatchmakingService.noteRaided, run.defenderUserId, run.snapshotPower, now, outcome.shieldUntil)
	end
	local player = Players:GetPlayerByUserId(run.raiderUserId)
	if status == "Committed" and player then
		pcall(IncomeService.refresh, player)
	end
	if outcome.escaped then
		RaidEvents.succeeded(run.raiderUserId, run.raidId, run.isRevenge) -- credited only; a pending escape is not counted
	end
	local said = if status == "Committed"
		then `moved {outcome.speciesId or "no critter"} and {outcome.glow} Glow`
		elseif status == "InFlight" then `in flight ({reason}); it lands on its own`
		else `refused ({reason}); nothing moved`
	print(
		`[RaidService] async raid {run.raidId}: {run.raiderUserId} escaped {run.defenderUserId}'s den`
			.. `{if run.isRevenge then " (revenge)" else ""}: {said}`
	)
	return outcome
end

-- Prompts -----------------------------------------------------------------------------------------

local function ensurePrompt(plot: number, padIndex: number, pad: BasePart): ProximityPrompt
	local prompt = prompts[pad]
	if prompt and prompt.Parent == pad then
		return prompt
	end
	-- DenWorldService destroys pad children when a den is released, so prompts are rebuilt here.
	local created = Instance.new("ProximityPrompt")
	created.Name = "StealPrompt"
	created.ActionText = "Steal"
	created.KeyboardKeyCode = Enum.KeyCode.F -- E is the den station's key
	created.HoldDuration = Config.LiveRaid.grabHoldSeconds + HOLD_GRACE
	created.MaxActivationDistance = PROMPT_DISTANCE
	created.RequiresLineOfSight = false
	-- Pads sit 6 studs apart: show only the nearest F prompt (one tap target on phones).
	created.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	created.Enabled = false
	created.PromptButtonHoldBegan:Connect(function(player: Player)
		RaidService.requestGrab(player, plot, padIndex)
	end)
	created.PromptButtonHoldEnded:Connect(function(player: Player)
		local hold = holds[player]
		if hold and hold.plot == plot and hold.padIndex == padIndex then
			holds[player] = nil
		end
	end)
	created.Parent = pad
	prompts[pad] = created
	return created
end

-- Would every grab from this den be refused right now, whoever asks? Live protection, the
-- post-loss safety window, or another carry from it under way (D-031). Display only.
local function denClosed(ownerUserId: number, ownerProfile: PlayerProfile): boolean
	local now = os.time()
	local loss = lastLoss[ownerUserId]
	return RaidRules.liveProtected(ownerProfile, now)
		or RaidRules.newPlayerShielded(ownerProfile, now)
		or (loss ~= nil and now < RaidRules.liveGrabReadyAt(loss.at))
		or (inFlight(ownerUserId, 0)) > 0
end

-- Shows a pad's prompt only while raids are on and it holds a critter that can be taken. Display
-- only: every grab is checked again on the server.
local function syncPrompts()
	local on = liveAllowed(false) -- a revenge needs this and more
	for plot = 1, Plots.Layout.plotCount do
		local ownerUserId, ownerProfile = ownerOf(plot)
		local open = on and ownerUserId ~= nil and ownerProfile ~= nil and not denClosed(ownerUserId, ownerProfile)
		-- Only the shown pads, and the profile's critters walked once per den, not once per pad.
		local byPad = if ownerProfile then RaidRules.padCritters(ownerProfile) else {}
		local pads = DenWorldService.getPads(plot)
		for padIndex = 1, DenWorldService.getShownPadCount(plot) do
			local prompt = ensurePrompt(plot, padIndex, pads[padIndex])
			local critter = byPad[padIndex]
			local species = if critter then CritterCatalog.get(critter.speciesId) else nil
			prompt.Enabled = open and species ~= nil and not isLocked(ownerUserId :: number, (critter :: Critter).uid)
			prompt.ObjectText = if species then species.name else ""
		end
	end
end

-- Studio test hook -------------------------------------------------------------------------------

local function setStandIn(plot: number, standIn: StandIn?)
	assert(RunService:IsStudio(), "stand-ins are Studio-only")
	local old = standIns[plot]
	standIns[plot] = standIn
	if old and old ~= standIn then
		lastLoss[old.userId] = nil
		for raider, carry in carries do
			if carry.defenderUserId == old.userId then
				drop(raider, carry, "stand-in removed")
			end
		end
	end
end

local function describe(): string
	local parts = {}
	for player, hold in holds do
		table.insert(parts, `{player.Name} holding den {hold.plot} pad {hold.padIndex}`)
	end
	for player, carry in carries do
		local revenge = if carry.revengeRaidId then `, revenge {carry.revengeRaidId}` else ""
		table.insert(
			parts,
			`{player.Name} carrying {carry.speciesId} from den {carry.plot} pad {carry.padIndex} (base {carry.liveBaseRate} Glow/s{revenge})`
		)
	end
	local lockCount = 0
	for _ in locked do
		lockCount += 1
	end
	table.insert(parts, `{lockCount} critter lock(s)`)
	table.insert(parts, TutorialDen.describe())
	if lastEscape then
		table.insert(parts, `last escape: {lastEscape}`)
	end
	for plot = 1, Plots.Layout.plotCount do
		if Lockdown.isActive(plot) then
			table.insert(parts, `den {plot} in Lockdown`)
		end
		local ownerUserId, ownerProfile = ownerOf(plot)
		local loss = if ownerUserId then lastLoss[ownerUserId] else nil
		if ownerProfile and RaidRules.liveProtected(ownerProfile, os.time()) then
			table.insert(parts, `den {plot} live-protected today`)
		end
		if loss then
			local wait = math.max(0, math.ceil(RaidRules.liveGrabReadyAt(loss.at) - os.time()))
			local ago = math.max(0, os.time() - math.floor(loss.at))
			table.insert(parts, `den {plot} last live loss {ago} s ago (grabs reopen in {wait} s)`)
		end
	end
	return table.concat(parts, "; ")
end

-- Lifecycle ---------------------------------------------------------------------------------------

-- One failing step must not stop the others or the next frame.
local function guard(name: string, step: () -> ())
	local ok, err = pcall(step)
	if not ok then
		warn(`[RaidService] {name} step failed: {err}`)
	end
end

local function onPlayerRemoving(player: Player)
	holds[player] = nil
	moves[player] = nil
	windows[player] = nil
	lastLoss[player.UserId] = nil -- the den is freed; the next owner starts clean
	local carry = carries[player]
	if carry then
		drop(player, carry, "raider left")
	end
	for raider, other in carries do
		if other.defenderUserId == player.UserId then
			drop(raider, other, "owner left")
		end
	end
end

function RaidService.start()
	if started then
		return
	end
	started = true
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not (remotes and remotes:IsA("Folder")) then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local function pushEvent(name: string): RemoteEvent
		local existing = (remotes :: Folder):FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local created = Instance.new("RemoteEvent")
		created.Name = name
		created.Parent = remotes
		return created
	end
	beingRaided = pushEvent(Net.Pushes.BeingRaidedLive)
	raidEnded = pushEvent(Net.Pushes.RaidEnded)

	IncomeService.setCritterLock(isLocked)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	DenWorldService.onCharacterPlaced(RaidService.characterPlaced)
	MatchmakingService.setServerMove(RaidService.serverMove)
	DenWorldService.onPlotAssigned(function(player: Player, plot: number)
		RaidService.serverMoved(player)
		guard("den attributes", function()
			refreshDen(plot)
		end)
	end)
	Lockdown.start(
		remotes :: Folder,
		function(plot: number): number?
			return (ownerOf(plot))
		end,
		rootOf,
		function(player: Player, delta: Vector3)
			-- Shift the last sample by exactly the server's push: the next sample then charges the
			-- client for what it moved, and never for what the server moved.
			local entry = moves[player]
			if entry then
				MoveWatch.shift(entry.watch, delta.X, delta.Z)
			end
			local carry = carries[player]
			if carry then
				carry.lastPos += delta
			end
		end
	)
	-- The guided first steal (P2.6r). A throw here must never stop raids.
	local tutorialStarted, tutorialError = pcall(TutorialDen.start, {
		rootOf = rootOf,
		busy = function(player: Player): boolean
			return carries[player] ~= nil or AsyncRaid.isRaiding(player)
		end,
		raidEnded = raidEnded,
	})
	if not tutorialStarted then
		warn(`[RaidService] tutorial den failed to start (raids go on): {tutorialError}`)
	end
	-- GetReplay; AsyncRaid records and saves (P1.4b). A throw here must never stop async raids.
	local replayStarted, replayError = pcall(ReplayStore.start, remotes :: Folder)
	if not replayStarted then
		warn(`[RaidService] replay store failed to start (raids go on, no replays): {replayError}`)
	end
	AsyncRaid.start({
		rootOf = rootOf,
		serverMove = RaidService.serverMove,
		isCarryingLive = RaidService.isCarrying,
		raidEnded = raidEnded,
		remotes = remotes :: Folder,
		onEscape = RaidService.onAsyncEscape,
		revengeTokenOpen = EscrowService.revengeTokenOpen,
	})
	-- Gear (P2.10). A throw here must never stop raids.
	local gearStarted, gearError = pcall(Gear.start, {
		remotes = remotes :: Folder,
		rootOf = rootOf,
		serverMove = RaidService.serverMove,
		liveAllowed = function(): boolean
			return liveAllowed(false)
		end,
		isCarryingLive = RaidService.isCarrying,
		asyncOf = AsyncRaid.gearContext,
		ownerRootOf = function(plot: number): BasePart?
			local _, _, root = ownerOf(plot)
			return root
		end,
	})
	if not gearStarted then
		warn(`[RaidService] gear failed to start (raids go on, no gear): {gearError}`)
	end
	if RunService:IsStudio() then
		local TestHook = require(RaidFolder.TestHook)
		TestHook.install({
			setStandIn = setStandIn,
			requestGrab = RaidService.requestGrab,
			isLocked = isLocked,
			describe = describe,
		})
	end

	local carryClock, promptClock = 0, PROMPT_TICK
	-- Nothing runs every frame: holds, carries and Lockdown at 10 Hz, prompts and den display at 2 Hz.
	RunService.Heartbeat:Connect(function(dt: number)
		carryClock += dt
		promptClock += dt
		if carryClock >= CARRY_TICK then
			carryClock = 0
			guard("holds", stepHolds)
			guard("lockdown", Lockdown.step)
			guard("moves", sampleMoves)
			guard("carries", stepCarries)
		end
		if promptClock >= PROMPT_TICK then
			promptClock = 0
			guard("prompts", syncPrompts)
			guard("den attributes", refreshDens) -- also catches profile loads and the UTC day roll
		end
	end)
end

return RaidService
