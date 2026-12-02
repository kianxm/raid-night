--!strict
--[[
	EventService (F23): night events (Haunted Moon and every later one). Data-driven: an event is a
	row of Config.Events.list and the pure rules are in Shared/Events. Nothing here is specific to
	one event.

	Clock. Every Config.Events.tickSeconds: want = eventsOn() and Events.activeEvent(config, now).
	Starting an event snapshots and applies its Lighting preset, pushes EventChanged to everyone and
	starts the wisps; ending it restores the snapshot exactly, removes the wisps and pushes again.
	Music is client-side (it obeys the music setting) and reads EventState.active and the Config row.

	Wisps. Every spawnEverySeconds, if fewer than maxAlive: a random free part tagged spawnTag gets
	a wisp, its kind rolled on the server at spawn. A wisp is anchored, has no collision, touch or
	query, lives lifetimeSeconds, and is picked up by the NEAREST player within pickupRange whose
	character is alive, profile loaded, who did not just teleport (RaidService.recentJump) and who
	is under the daily cap. The wisp is destroyed first, then shards are granted (DataService) and
	the player's state pushed. There is no wisp remote: pickup is server-side only.

	Raid shards. RaidEvents.succeeded calls EventService.onEscape (found by name, under pcall) inside
	its counted-once branch, after escrow credited the loot.

	Shop. BuyEventItem validates its one argument, then DataService.buyEventItem does the whole check
	and write in one synchronous block (Events.buy). EventService never writes moonShards, eventBuys
	or eventShardsToday itself, and shards are earn-only (PurchaseService never touches them).

	Remotes (names in Shared/Net): GetEventState, BuyEventItem (RemoteFunctions), EventChanged
	(RemoteEvent push). Every request counts against its Net.Limits entry per player.

	Studio only (attributes read behind IsStudio(), never saved; docs/contracts.md):
	  ServerStorage.StudioEvents = true       counts the events flag as on (StudioFlagOff_events wins)
	  ServerStorage.StudioEventOpen = "<id>"  opens that row from the moment it is set, for
	                                          StudioEventSeconds (default 3600)
	  ServerStorage.StudioEventNow = <unix s> replaces `now` for every event decision
	  ServerStorage.EventTestHook             BindableFunction: ("grant", userId, n), ("state", userId)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Events = require(Shared:WaitForChild("Events"))
local Net = require(Shared:WaitForChild("Net"))
local RateLimit = require(Shared:WaitForChild("RateLimit")) :: any
local Types = require(Shared:WaitForChild("Types"))

local ServerRoot = script.Parent.Parent
local AnalyticsService = require(script.Parent:WaitForChild("AnalyticsService")) :: any
local DataService = require(script.Parent:WaitForChild("DataService")) :: any
local FlagService = require(script.Parent:WaitForChild("FlagService")) :: any
local IncomeService = require(script.Parent:WaitForChild("IncomeService")) :: any
local RaidService = require(script.Parent:WaitForChild("RaidService")) :: any
local StudioFlags = require(ServerRoot:WaitForChild("StudioFlags")) :: any

local EventService = {}

type Event = Events.Event

type Wisp = {
	instance: Instance,
	position: Vector3,
	shards: number,
	kind: string,
	expiresAt: number, -- os.clock()
	spot: BasePart,
}

type Snapshot = {
	lighting: { [string]: any },
	atmosphere: Atmosphere?,
	atmosphereCreated: boolean,
	atmosphereValues: { [string]: any },
	sky: Sky?,
	skyValues: { [string]: any },
}

local DEFAULT_FORCED_SECONDS = 3600
local WISP_COLORS: { [string]: Color3 } = {
	Faint = Color3.fromRGB(185, 166, 255),
	Bright = Color3.fromRGB(255, 224, 138),
	Haunted = Color3.fromRGB(255, 123, 216),
}
local DEFAULT_WISP_COLOR = Color3.fromRGB(200, 180, 255)

local random = Random.new()
local active: Event? = nil
local snapshot: Snapshot? = nil
local wisps: { Wisp } = {}
local wispFolder: Folder? = nil
local nextSpawnAt = 0
local forced: { id: string, event: Event }? = nil
local seenStarted: { [Player]: boolean } = {}
local windows: { [Player]: RateLimit.State } = setmetatable({}, { __mode = "k" }) :: any
local warnedNoSpots = false
local warnedNoSky = false
local started = false
local eventChanged: RemoteEvent? = nil

-- Studio ----------------------------------------------------------------------------------------

-- A ServerStorage attribute, read only in Studio (a live server always gets nil).
local function studioAttr(name: string): any
	if not RunService:IsStudio() then
		return nil
	end
	return ServerStorage:GetAttribute(name)
end

-- The clock every event decision uses: the server's, or in Studio the StudioEventNow override.
local function eventNow(): number
	local override = studioAttr("StudioEventNow")
	if type(override) == "number" and override == override and override >= 0 and override < math.huge then
		return override
	end
	return os.time()
end

-- The active row, or nil. A Studio-forced row (a copy with its own window) wins over the clock.
local function currentEvent(now: number): Event?
	if not StudioFlags.eventsOn() then
		return nil
	end
	local wanted = studioAttr("StudioEventOpen")
	if type(wanted) == "string" then
		if forced == nil or forced.id ~= wanted then
			forced = nil
			for _, row in (Config.Events :: any).list do
				if row.id == wanted then
					local seconds = studioAttr("StudioEventSeconds")
					if not (type(seconds) == "number" and seconds > 0 and seconds < math.huge) then
						seconds = DEFAULT_FORCED_SECONDS
					end
					seconds = math.min(seconds, (Config.Events :: any).maxWindowSeconds)
					forced = { id = wanted, event = Events.withWindow(row, now, now + seconds) }
					break
				end
			end
			if forced == nil then
				warn(`[EventService] StudioEventOpen names no event: {wanted}`)
			end
		end
		if forced and Events.isOpen(forced.event, now) then
			return forced.event
		end
	else
		forced = nil
	end
	return Events.activeEvent(Config.Events :: any, now)
end

-- Remotes -----------------------------------------------------------------------------------------

local function remoteOf(className: string, name: string): Instance
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not (folder and folder:IsA("Folder")) then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	local existing = (folder :: Folder):FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	local remote = Instance.new(className :: any)
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function take(player: Player, name: string, limit: number): boolean
	local state = windows[player]
	if state == nil then
		state = {}
		windows[player] = state
	end
	return RateLimit.take(state, name, limit, os.clock())
end

-- State and pushes ----------------------------------------------------------------------------------

local function stateFor(profile: Types.PlayerProfile, gained: number?, capped: boolean?): Net.EventState
	local state = Events.state(profile, active, eventNow(), Config.Events :: any)
	state.gained = gained
	state.capped = capped
	return state
end

-- Once per player per session while an event is active: the analytics event.
local function noteSeen(player: Player)
	local event = active
	if event == nil or seenStarted[player] then
		return
	end
	seenStarted[player] = true
	local hours = math.max(0, (eventNow() - event.startsAt) / 3600)
	AnalyticsService.track(player, "event_started_seen", { hoursSinceStart = hours })
end

local function pushTo(player: Player, gained: number?, capped: boolean?)
	local remote = eventChanged
	local profile = DataService.getProfile(player.UserId)
	if remote == nil or profile == nil or player.Parent ~= Players then
		return
	end
	remote:FireClient(player, stateFor(profile, gained, capped))
	noteSeen(player)
end

local function pushAll()
	for _, player in Players:GetPlayers() do
		pushTo(player, nil, nil)
	end
end

-- Lighting ------------------------------------------------------------------------------------------

local function colorOf(hex: string): Color3
	local r, g, b = Events.parseHex(hex)
	return Color3.fromRGB(r or 0, g or 0, b or 0)
end

local function valueOf(kind: string, value: any): any
	return if kind == "color" then colorOf(value) else value
end

local function applyKeys(
	target: Instance,
	values: any,
	allowed: { [string]: string },
	skip: { string }?,
	into: { [string]: any }
)
	for key, value in values do
		if skip and table.find(skip, key) then
			continue
		end
		local kind = if type(key) == "string" then allowed[key] else nil
		if kind then
			into[key] = (target :: any)[key]; -- the value to put back
			(target :: any)[key] = valueOf(kind, value)
		end
	end
end

local function applyLighting(event: Event)
	local preset: any = event.lighting
	local snap: Snapshot = {
		lighting = {},
		atmosphere = nil,
		atmosphereCreated = false,
		atmosphereValues = {},
		sky = nil,
		skyValues = {},
	}
	snapshot = snap -- recorded before any write: each key is saved in `snap` just before it changes
	applyKeys(Lighting, preset, Events.LIGHTING_KEYS, { "atmosphere", "sky" }, snap.lighting)
	if type(preset.atmosphere) == "table" then
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmosphere == nil then
			atmosphere = Instance.new("Atmosphere")
			atmosphere.Name = "EventAtmosphere"
			atmosphere.Parent = Lighting
			snap.atmosphereCreated = true
		end
		snap.atmosphere = atmosphere
		applyKeys(atmosphere :: Atmosphere, preset.atmosphere, Events.ATMOSPHERE_KEYS, nil, snap.atmosphereValues)
	end
	if type(preset.sky) == "table" then
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky then
			snap.sky = sky
			applyKeys(sky, preset.sky, Events.SKY_KEYS, nil, snap.skyValues)
		elseif not warnedNoSky then
			warnedNoSky = true
			warn("[EventService] Lighting has no Sky: the event moon is not applied")
		end
	end
end

local function restoreKeys(target: Instance?, values: { [string]: any })
	if target == nil then
		return
	end
	for key, value in values do
		(target :: any)[key] = value
	end
end

local function restoreLighting()
	local snap = snapshot
	if snap == nil then
		return
	end
	restoreKeys(Lighting, snap.lighting)
	if snap.atmosphere then
		if snap.atmosphereCreated then
			snap.atmosphere:Destroy()
		else
			restoreKeys(snap.atmosphere, snap.atmosphereValues)
		end
	end
	if snap.sky and snap.sky.Parent then
		restoreKeys(snap.sky, snap.skyValues)
	end
	snapshot = nil -- only once everything is back; a throw above leaves it for the next tick to retry
end

-- Wisps -----------------------------------------------------------------------------------------------

local function folder(): Folder
	local existing = wispFolder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "EventWisps"
	created.Parent = workspace
	wispFolder = created
	return created
end

local function locked(instance: Instance)
	local parts = instance:GetDescendants()
	table.insert(parts, instance)
	for _, item in parts do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("BaseScript") then
			item:Destroy() -- templates are script-free; never trust it
		end
	end
end

local function buildWisp(kind: string, shards: number, cframe: CFrame): Instance
	local assets = ServerStorage:FindFirstChild("EventAssets")
	local template = if assets then assets:FindFirstChild(`Wisp_{kind}`) else nil
	local instance: Instance
	if template and (template:IsA("BasePart") or template:IsA("Model")) then
		instance = template:Clone()
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		local size = 2 + math.min(shards, 10) * 0.15
		ball.Size = Vector3.new(size, size, size)
		ball.Material = Enum.Material.Neon
		ball.Color = WISP_COLORS[kind] or DEFAULT_WISP_COLOR
		ball.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = ball.Color
		light.Range = 12
		light.Brightness = 1.5
		light.Parent = ball
		instance = ball
	end
	locked(instance)
	instance.Name = "Wisp"
	instance:SetAttribute("WispKind", kind) -- display only
	if instance:IsA("BasePart") then
		instance.CFrame = cframe
	else
		(instance :: Model):PivotTo(cframe)
	end
	instance.Parent = folder()
	return instance
end

local function removeWisp(wisp: Wisp)
	local index = table.find(wisps, wisp)
	if index then
		table.remove(wisps, index)
	end
	wisp.instance:Destroy()
end

local function despawnAll()
	for index = #wisps, 1, -1 do
		wisps[index].instance:Destroy()
		wisps[index] = nil
	end
end

local function freeSpots(tag: string): { BasePart }
	local taken: { [Instance]: boolean } = {}
	for _, wisp in wisps do
		taken[wisp.spot] = true
	end
	local free: { BasePart } = {}
	for _, item in CollectionService:GetTagged(tag) do
		if item:IsA("BasePart") and item:IsDescendantOf(workspace) and not taken[item] then
			table.insert(free, item)
		end
	end
	return free
end

local function spawnWisp(event: Event)
	if #wisps >= event.wisps.maxAlive then
		return
	end
	local spots = freeSpots(event.wisps.spawnTag)
	if #spots == 0 then
		if not warnedNoSpots and #CollectionService:GetTagged(event.wisps.spawnTag) == 0 then
			warnedNoSpots = true
			warn(`[EventService] no parts tagged {event.wisps.spawnTag}: no wisps spawn`)
		end
		return
	end
	local spot = spots[random:NextInteger(1, #spots)]
	local odds = Events.rollWisp(event.wisps.odds, random:NextNumber())
	if odds == nil then
		return
	end
	local instance = buildWisp(odds.kind, odds.shards, spot.CFrame)
	table.insert(wisps, {
		instance = instance,
		position = spot.Position,
		shards = odds.shards,
		kind = odds.kind,
		expiresAt = os.clock() + event.wisps.lifetimeSeconds,
		spot = spot,
	})
end

-- Is this player allowed to pick a wisp up now? Returns their distance, or nil.
local function reach(player: Player, wisp: Wisp, event: Event, now: number): number?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
		return nil
	end
	local profile = DataService.getProfile(player.UserId)
	if profile == nil then
		return nil
	end
	if Events.shardsToday(profile, now) >= (Config.Events :: any).dailyShardCap then
		return nil -- a capped player does not consume a wisp
	end
	-- Samples the player's position first (RaidService.recentJump); a failed check is a refusal.
	local ok, jumped = pcall(RaidService.recentJump, player)
	if not ok or jumped then
		return nil
	end
	local distance = (root.Position - wisp.position).Magnitude
	return if distance <= event.wisps.pickupRange then distance else nil
end

local function pickup(wisp: Wisp, player: Player)
	removeWisp(wisp) -- first: no second player can take the same wisp
	local cap = (Config.Events :: any).dailyShardCap
	local granted = DataService.grantEventShards(player.UserId, wisp.shards, eventNow(), cap)
	local profile = DataService.getProfile(player.UserId)
	if granted > 0 and profile then
		AnalyticsService.economy(player, "WispShards", granted, Events.shards(profile))
	end
	AnalyticsService.track(player, "event_wisp_collected", { shards = granted, capped = granted < wisp.shards })
	pushTo(player, granted, granted < wisp.shards)
end

local function pickupStep()
	local event = active
	if event == nil or #wisps == 0 then
		return
	end
	local clock = os.clock()
	local now = eventNow()
	for index = #wisps, 1, -1 do
		local wisp = wisps[index]
		if wisp == nil then
			continue
		end
		if clock >= wisp.expiresAt or wisp.instance.Parent == nil then
			removeWisp(wisp)
			continue
		end
		local best: Player? = nil
		local bestDistance = math.huge
		for _, player in Players:GetPlayers() do
			local distance = reach(player, wisp, event, now)
			if distance and distance < bestDistance then
				best, bestDistance = player, distance
			end
		end
		if best then
			pickup(wisp, best)
		end
	end
end

-- The clock --------------------------------------------------------------------------------------------

local function startEvent(event: Event)
	if snapshot ~= nil then
		-- An earlier restore failed and the original Lighting is still held. Retry it; never apply a
		-- new preset over it, or the original would be lost (review 21 nit B). Try again next tick.
		pcall(restoreLighting)
		if snapshot ~= nil then
			return
		end
	end
	active = event
	seenStarted = {}
	warnedNoSpots = false
	local lit, err = pcall(applyLighting, event)
	if not lit then
		warn(`[EventService] applying the event Lighting failed: {err}`) -- the snapshot still restores it
	end
	nextSpawnAt = os.clock()
	print(`[EventService] {event.id} started (ends {event.endsAt})`)
	pushAll()
end

local function stopEvent()
	local ended = active
	-- Restore first, under its own pcall, then clear `active` (a throw must not skip the restore).
	local restored, err = pcall(restoreLighting)
	if not restored then
		warn(`[EventService] restoring Lighting failed, retrying next tick: {err}`)
	end
	pcall(despawnAll)
	active = nil
	if ended then
		print(`[EventService] {ended.id} ended`)
	end
	pushAll()
end

local function tick()
	if active == nil and snapshot ~= nil then
		pcall(restoreLighting) -- a restore that failed at the end of an event
	end
	local want = currentEvent(eventNow())
	local current = active
	if current and (want == nil or want.id ~= current.id) then
		stopEvent()
		current = nil
	end
	if want and current == nil then
		startEvent(want)
	end
	local event = active
	if event and os.clock() >= nextSpawnAt then
		nextSpawnAt = os.clock() + event.wisps.spawnEverySeconds
		spawnWisp(event)
	end
end

-- Raid shards ------------------------------------------------------------------------------------------

-- RaidEvents.succeeded, once per raidId, after escrow credited the loot: shards for an escape.
function EventService.onEscape(userId: number, _raidId: string, isRevenge: boolean)
	local event = active
	if event == nil or not StudioFlags.eventsOn() then
		return
	end
	local amount = if isRevenge then event.raidShards.revengeEscape else event.raidShards.escape
	local cap = (Config.Events :: any).dailyShardCap
	local granted = DataService.grantEventShards(userId, amount, eventNow(), cap)
	local player = Players:GetPlayerByUserId(userId)
	if player == nil then
		return
	end
	local profile = DataService.getProfile(userId)
	if granted > 0 and profile then
		AnalyticsService.economy(player, "RaidShards", granted, Events.shards(profile))
	end
	pushTo(player, granted, granted < amount)
end

-- Requests ---------------------------------------------------------------------------------------------

local function refusal(reason: string, shards: number): Net.EventBuyResult
	return { ok = false, reason = reason, shards = shards }
end

local function onGetState(player: Player): Net.EventState?
	if not take(player, Net.Requests.GetEventState, Net.Limits.GetEventState) then
		return nil
	end
	local profile = DataService.getProfile(player.UserId)
	if profile == nil then
		return nil
	end
	local state = stateFor(profile, nil, nil)
	noteSeen(player)
	return state
end

-- The player's real balance for a refusal (0 when no profile is loaded), per Net.EventBuyResult.
local function balanceOf(player: Player): number
	local profile = DataService.getProfile(player.UserId)
	return if profile then Events.shards(profile) else 0
end

local function onBuy(player: Player, itemId: any): Net.EventBuyResult
	if not take(player, Net.Requests.BuyEventItem, Net.Limits.BuyEventItem) then
		return refusal("UnknownItem", balanceOf(player))
	end
	if
		type(itemId) ~= "string"
		or #itemId == 0
		or #itemId > Events.ID_MAX_LENGTH
		or not string.match(itemId, Events.ID_PATTERN)
	then
		return refusal("UnknownItem", balanceOf(player))
	end
	local profile = DataService.getProfile(player.UserId)
	if profile == nil then
		return refusal("NotLoaded", 0)
	end
	if not StudioFlags.eventsOn() then
		return refusal("SwitchedOff", Events.shards(profile))
	end
	local event = active
	if event == nil then
		return refusal("NoEvent", Events.shards(profile))
	end
	local item: Events.ShopItem? = nil
	for _, row in event.shop do
		if row.id == itemId then
			item = row
			break
		end
	end
	if item == nil then
		return refusal("UnknownItem", Events.shards(profile))
	end
	local critter, reason = DataService.buyEventItem(player.UserId, event, itemId, eventNow(), {
		uid = HttpService:GenerateGUID(false),
		tierRoll = random:NextNumber(),
		speciesRoll = random:NextNumber(),
		mutationRoll = random:NextNumber(),
		maxTier = Config.Economy.eggMaxTier :: Types.Tier,
	})
	if critter == nil then
		return refusal(reason or "UnknownItem", Events.shards(profile))
	end
	-- Bought: nothing after the debit may turn the sale into a refusal.
	local uid = critter.uid
	local ok, err = pcall(function()
		IncomeService.refresh(player) -- accrues first, then auto-places (D-027)
		AnalyticsService.economy(player, "EventShop", item.price, Events.shards(profile))
		AnalyticsService.track(player, "event_item_bought", {
			kind = item.kind,
			price = item.price,
			mutation = critter.mutation,
		})
		pushTo(player, nil, nil)
	end)
	if not ok then
		warn(`[EventService] after the event purchase failed for {player.UserId}: {err}`)
	end
	local current = profile.critters[uid] or critter
	return { ok = true, critter = table.clone(current), shards = Events.shards(profile) }
end

local function guarded(name: string, failValue: any, handler: (Player, any?) -> any): (Player, any?) -> any
	return function(player: Player, argument: any?): any
		local ok, result = pcall(handler, player, argument)
		if not ok then
			warn(`[EventService] {name} failed for {player.UserId}: {result}`)
			return failValue
		end
		return result
	end
end

local function installTestHook()
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableFunction")
	hook.Name = "EventTestHook"
	hook.OnInvoke = function(command: any, userId: any, amount: any): any
		if type(userId) ~= "number" then
			return "bad userId"
		end
		if command == "grant" then
			local granted =
				DataService.grantEventShards(userId, amount, eventNow(), (Config.Events :: any).dailyShardCap)
			local player = Players:GetPlayerByUserId(userId)
			if player then
				pushTo(player, granted, granted < (if type(amount) == "number" then amount else 0))
			end
			return granted
		elseif command == "state" then
			local profile = DataService.getProfile(userId)
			if profile == nil then
				return "not loaded"
			end
			return HttpService:JSONEncode(stateFor(profile, nil, nil))
		end
		return "unknown command"
	end
	hook.Parent = ServerStorage
end

function EventService.start()
	if started then
		return
	end
	started = true
	eventChanged = remoteOf("RemoteEvent", Net.Pushes.EventChanged) :: RemoteEvent
	(remoteOf("RemoteFunction", Net.Requests.GetEventState) :: RemoteFunction).OnServerInvoke =
		guarded(Net.Requests.GetEventState, nil, onGetState) :: any
	(remoteOf("RemoteFunction", Net.Requests.BuyEventItem) :: RemoteFunction).OnServerInvoke =
		guarded(Net.Requests.BuyEventItem, refusal("UnknownItem", 0), onBuy) :: any
	installTestHook()

	local problems = Events.validateConfig(Config.Events)
	if #problems > 0 then
		warn(`[EventService] Config.Events is invalid, events stay off:\n{table.concat(problems, "\n")}`)
		return
	end

	DataService.onProfileLoaded(function(player: Player)
		pushTo(player, nil, nil)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		seenStarted[player] = nil
		windows[player] = nil
	end)
	FlagService.onChanged(function()
		task.defer(function()
			local ok, err = pcall(tick)
			if not ok then
				warn(`[EventService] tick failed: {err}`)
			end
		end)
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(tick)
			if not ok then
				warn(`[EventService] tick failed: {err}`)
			end
			task.wait((Config.Events :: any).tickSeconds)
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(pickupStep)
			if not ok then
				warn(`[EventService] pickup failed: {err}`)
			end
			task.wait((Config.Events :: any).pickupCheckSeconds)
		end
	end)
end

return EventService
