--!strict
--[[
	Events (F23): pure logic for night events (Haunted Moon and every later one). No Roblox
	services: `now` and every random roll are arguments, so Lune tests it all.

	An event is a row of Config.Events.list. The window is startsAt <= now < endsAt (unix seconds
	UTC). A bad window (non-numeric, NaN, 0/0, reversed, longer than maxWindowSeconds) counts as off.

	Saved fields, all optional with a default and no migration (D-005), written ONLY through
	DataService.grantEventShards and DataService.buyEventItem (which call grantShards and buy here):
	  moonShards       number?                          the wallet; default 0
	  eventBuys        { ["<eventId>/<itemId>"]: number }?   purchases (not ownership); default none
	  eventShardsToday { day: number, amount: number }?     day = floor(now / 86400); default none
	A corrupt stored value (non-number, NaN, negative, infinite, fractional) reads as the default.
	Nothing here yields, and every write happens after every check, in one block.
]]

local Config = require("./Config")
local CritterCatalog = require("./CritterCatalog")
local Economy = require("./Economy")
local Net = require("./Net")
local Types = require("./Types")

local Events = {}

type PlayerProfile = Types.PlayerProfile
type Critter = Types.Critter
type Tier = Types.Tier
type Mutation = Types.Mutation

export type WispOdds = { kind: string, weight: number, shards: number }
export type MutationOdds = { mutation: Mutation, weight: number }
export type ShopItem = {
	id: string,
	kind: "egg" | "critter",
	price: number,
	speciesId: string?,
	limitPerEvent: number?,
	mutationOdds: { MutationOdds }?,
}
export type Event = {
	id: string,
	name: string,
	startsAt: number,
	endsAt: number,
	lighting: { [string]: any },
	music: { id: number, volume: number },
	wisps: {
		spawnTag: string,
		spawnEverySeconds: number,
		maxAlive: number,
		lifetimeSeconds: number,
		pickupRange: number,
		odds: { WispOdds },
	},
	raidShards: { escape: number, revengeEscape: number },
	shop: { ShopItem },
}
export type EventsConfig = {
	tickSeconds: number,
	pickupCheckSeconds: number,
	maxWindowSeconds: number,
	dailyShardCap: number,
	list: { Event },
}
-- uid: a fresh GUID. The three rolls are uniform [0, 1); a bad roll is clamped into range.
export type BuyRolls = { uid: string, tierRoll: number, speciesRoll: number, mutationRoll: number, maxTier: Tier }

local DAY = 86400
Events.ID_PATTERN = "^[%w_]+$"
Events.ID_MAX_LENGTH = 32
-- Lighting keys the server may apply, by value kind. Anything else in Config is a validateConfig error.
Events.LIGHTING_KEYS = table.freeze({
	ClockTime = "number",
	Brightness = "number",
	ExposureCompensation = "number",
	Ambient = "color",
	OutdoorAmbient = "color",
	ColorShift_Top = "color",
	ColorShift_Bottom = "color",
	FogColor = "color",
	FogStart = "number",
	FogEnd = "number",
}) :: { [string]: string }
Events.ATMOSPHERE_KEYS = table.freeze({
	Density = "number",
	Offset = "number",
	Color = "color",
	Decay = "color",
	Glare = "number",
	Haze = "number",
}) :: { [string]: string }
Events.SKY_KEYS = table.freeze({ MoonAngularSize = "number", StarCount = "number" }) :: { [string]: string }

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isCount(value: any): boolean -- a whole number, at least 0
	return isFinite(value) and value >= 0 and value == math.floor(value)
end

local function isPositiveInt(value: any): boolean
	return isCount(value) and value >= 1
end

-- A stored count read safely: anything that is not a whole number >= 0 is 0.
local function cleanCount(value: any): number
	return if isCount(value) then value else 0
end

-- "#RRGGBB" -> r, g, b (0..255), or nil.
function Events.parseHex(text: any): (number?, number?, number?)
	if type(text) ~= "string" then
		return nil, nil, nil
	end
	local r, g, b = string.match(text, "^#(%x%x)(%x%x)(%x%x)$")
	if not r then
		return nil, nil, nil
	end
	return tonumber(r, 16), tonumber(g :: string, 16), tonumber(b :: string, 16)
end

-- The UTC day index of `now`.
function Events.dayOf(now: number): number
	return math.floor(now / DAY)
end

-- Windows ------------------------------------------------------------------------------------------

-- True when the event's own window has real, ordered numbers (no length rule; see activeEvent).
local function windowOrdered(event: any): boolean
	return type(event) == "table"
		and isFinite(event.startsAt)
		and isFinite(event.endsAt)
		and event.startsAt >= 0
		and event.startsAt < event.endsAt
end

-- True when `now` is inside the event's window (end exclusive).
function Events.isOpen(event: Event?, now: any): boolean
	return event ~= nil and windowOrdered(event) and isFinite(now) and event.startsAt <= now and now < event.endsAt
end

-- The first event of config.list whose window is valid and open at `now`, or nil.
function Events.activeEvent(config: EventsConfig, now: any): Event?
	if not isFinite(now) then
		return nil
	end
	local maxWindow = config.maxWindowSeconds
	for _, event in config.list do
		if windowOrdered(event) and isFinite(maxWindow) and event.endsAt - event.startsAt <= maxWindow then
			if Events.isOpen(event, now) then
				return event
			end
		end
	end
	return nil
end

-- A frozen copy of `event` with another window. The Studio clock uses it to open a 0/0 row.
function Events.withWindow(event: Event, startsAt: number, endsAt: number): Event
	local copy = table.clone(event)
	copy.startsAt = startsAt
	copy.endsAt = endsAt
	return table.freeze(copy) :: any
end

-- Rolls ----------------------------------------------------------------------------------------------

-- A roll clamped into [0, 1): NaN, non-numbers and negatives read 0; 1 and up read just under 1.
function Events.cleanRoll(roll: any): number
	if not isFinite(roll) then
		if roll == math.huge then
			return 1 - 2 ^ -53
		end
		return 0
	end
	return math.clamp(roll, 0, 1 - 2 ^ -53)
end

local function pick<T>(rows: { T }, weightOf: (T) -> number, roll: any): T?
	local value = Events.cleanRoll(roll)
	local total = 0
	for _, row in rows do
		total += weightOf(row)
	end
	if #rows == 0 or not (total > 0) then
		return nil
	end
	local cumulative = 0
	for _, row in rows do
		cumulative += weightOf(row) / total
		if value < cumulative then
			return row
		end
	end
	return rows[#rows] -- a rounding sliver at the top belongs to the last row
end

-- The wisp kind for a roll (cumulative over the weights, in order).
function Events.rollWisp(odds: { WispOdds }, roll: any): WispOdds?
	return pick(odds, function(row)
		return row.weight
	end, roll)
end

-- The mutation for a roll.
function Events.rollMutation(odds: { MutationOdds }, roll: any): Mutation
	local row = pick(odds, function(item)
		return item.weight
	end, roll)
	return if row then row.mutation else "None"
end

-- Saved fields ----------------------------------------------------------------------------------------

function Events.shards(profile: PlayerProfile): number
	return cleanCount(profile.moonShards)
end

local function buyKey(eventId: string, itemId: string): string
	return `{eventId}/{itemId}`
end

-- How many times the player bought `itemId` in `eventId` (purchases, not ownership).
function Events.bought(profile: PlayerProfile, eventId: string, itemId: string): number
	local buys = profile.eventBuys
	if type(buys) ~= "table" then
		return 0
	end
	return cleanCount(buys[buyKey(eventId, itemId)])
end

-- Shards earned on the UTC day of `now` (0 when the stored day is another day or corrupt).
function Events.shardsToday(profile: PlayerProfile, now: any): number
	local record = profile.eventShardsToday
	if type(record) ~= "table" or not isFinite(now) then
		return 0
	end
	if record.day ~= Events.dayOf(now) then
		return 0
	end
	return cleanCount(record.amount)
end

--[[
	Grants `amount` Moon Shards, never past `cap` for the UTC day of `now`. Returns the amount
	granted (0 when nothing was). `amount` and `cap` must be whole numbers >= 1 and `now` finite,
	else nothing is granted and nothing is written.
]]
function Events.grantShards(profile: PlayerProfile, amount: any, now: any, cap: any): number
	if not (isPositiveInt(amount) and isPositiveInt(cap) and isFinite(now) and now >= 0) then
		return 0
	end
	local today = Events.shardsToday(profile, now)
	local granted = math.min(amount, cap - today)
	if not (granted >= 1) then
		return 0
	end
	local p: any = profile
	p.moonShards = Events.shards(profile) + granted
	p.eventShardsToday = { day = Events.dayOf(now), amount = today + granted }
	return granted
end

-- The shop ---------------------------------------------------------------------------------------------

local function findItem(event: Event, itemId: any): ShopItem?
	if type(itemId) ~= "string" then
		return nil
	end
	for _, item in event.shop do
		if item.id == itemId then
			return item
		end
	end
	return nil
end

--[[
	Can the player buy `itemId` now? (true) or (false, reason): NoEvent (no event or closed window),
	UnknownItem (not in the shop, or a bad price), Limit (limitPerEvent purchases already made),
	NotEnoughShards. Writes nothing.
]]
function Events.canBuy(profile: PlayerProfile, event: Event?, itemId: any, now: any): (boolean, string?)
	if event == nil or not Events.isOpen(event, now) then
		return false, "NoEvent"
	end
	local item = findItem(event, itemId)
	if item == nil or not isPositiveInt(item.price) then
		return false, "UnknownItem"
	end
	local limit = item.limitPerEvent
	if limit ~= nil and Events.bought(profile, event.id, item.id) >= limit then
		return false, "Limit"
	end
	if not (Events.shards(profile) >= item.price) then
		return false, "NotEnoughShards"
	end
	return true, nil
end

--[[
	Buys `itemId`: one block, every check first. On success it debits moonShards, counts the
	purchase in eventBuys and adds the new critter (placement "Inventory", a fresh uid) to the
	profile, and returns the critter. On refusal it returns (nil, reason) and writes nothing.
	Reasons: those of canBuy, plus "UidTaken" (the uid exists: never overwrite a critter),
	"BadRolls" (a bad uid or tier) and "NoSpecies".
	  egg      a normal egg (Economy.rollTierUpTo / rollSpecies, never event-only) plus a mutation roll
	  critter  the item's species, which must exist and be eventOnly, mutation "None"
]]
function Events.buy(profile: PlayerProfile, event: Event?, itemId: any, now: any, rolls: BuyRolls): (Critter?, string?)
	local ok, reason = Events.canBuy(profile, event, itemId, now)
	if not ok or event == nil then
		return nil, reason
	end
	local item = findItem(event, itemId) :: ShopItem
	if type(rolls) ~= "table" or type(rolls.uid) ~= "string" or rolls.uid == "" or #rolls.uid > 64 then
		return nil, "BadRolls"
	end
	if profile.critters[rolls.uid] ~= nil then
		return nil, "UidTaken"
	end
	local speciesId: string
	local mutation: Mutation = "None"
	if item.kind == "egg" then
		if CritterCatalog.tierRank(rolls.maxTier) == 0 or item.mutationOdds == nil then
			return nil, "BadRolls"
		end
		local tier = Economy.rollTierUpTo(Events.cleanRoll(rolls.tierRoll), rolls.maxTier)
		local species = Economy.rollSpecies(tier, Events.cleanRoll(rolls.speciesRoll))
		if species == nil then
			return nil, "NoSpecies"
		end
		speciesId = species.id
		mutation = Events.rollMutation(item.mutationOdds, rolls.mutationRoll)
	elseif item.kind == "critter" then
		local species = if item.speciesId then CritterCatalog.get(item.speciesId) else nil
		if species == nil or not species.eventOnly then
			return nil, "UnknownItem"
		end
		speciesId = species.id
	else
		return nil, "UnknownItem"
	end

	-- Every check passed: write.
	local p: any = profile
	local key = buyKey(event.id, item.id)
	local buys = p.eventBuys
	if type(buys) ~= "table" then
		buys = {}
		p.eventBuys = buys
	end
	p.moonShards = Events.shards(profile) - item.price
	buys[key] = Events.bought(profile, event.id, item.id) + 1
	local critter: Critter = {
		uid = rolls.uid,
		speciesId = speciesId,
		mutation = mutation,
		placement = "Inventory",
		padIndex = nil,
		acquiredAt = now,
		stolenLockUntil = nil,
		untradeable = nil,
	}
	profile.critters[critter.uid] = critter
	return critter, nil
end

-- State for the client ----------------------------------------------------------------------------------

--[[
	What the panel shows. `event` nil (or closed at `now`) = inactive: only the balance. Odds and
	prices come from the same rows the rolls use. Every table is fresh.
]]
function Events.state(profile: PlayerProfile, event: Event?, now: any, config: EventsConfig): Net.EventState
	local state: Net.EventState = { active = false, shards = Events.shards(profile) }
	if event == nil or not Events.isOpen(event, now) then
		return state
	end
	state.active = true
	state.eventId = event.id
	state.name = event.name
	state.endsAt = event.endsAt
	state.shardsToday = Events.shardsToday(profile, now)
	state.dailyCap = config.dailyShardCap
	local wispTotal = 0
	for _, row in event.wisps.odds do
		wispTotal += row.weight
	end
	local wispOdds = {}
	for _, row in event.wisps.odds do
		table.insert(wispOdds, { kind = row.kind, chance = row.weight / wispTotal, shards = row.shards })
	end
	state.wispOdds = wispOdds
	local shop: { Net.EventShopRow } = {}
	for _, item in event.shop do
		local row: Net.EventShopRow = {
			id = item.id,
			kind = item.kind,
			price = item.price,
			speciesId = item.speciesId,
			limit = item.limitPerEvent,
			bought = Events.bought(profile, event.id, item.id),
		}
		if item.kind == "egg" then
			row.tierOdds = Economy.eggTierOdds(Config.Economy.eggMaxTier :: Tier)
			local total = 0
			for _, odds in item.mutationOdds or {} do
				total += odds.weight
			end
			local mutations = {}
			for _, odds in item.mutationOdds or {} do
				table.insert(mutations, { mutation = odds.mutation, chance = odds.weight / total })
			end
			row.mutationOdds = mutations
		end
		table.insert(shop, row)
	end
	state.shop = shop
	return state
end

-- Config checks -----------------------------------------------------------------------------------------

local function checkIdLike(errors: { string }, where: string, id: any)
	if type(id) ~= "string" or #id == 0 or #id > Events.ID_MAX_LENGTH or not string.match(id, "^[a-z0-9_]+$") then
		table.insert(errors, `{where}: id must be 1 to {Events.ID_MAX_LENGTH} characters of a-z, 0-9, _`)
	end
end

local function checkValues(
	errors: { string },
	where: string,
	values: any,
	allowed: { [string]: string },
	skip: { string }?
)
	if type(values) ~= "table" then
		table.insert(errors, `{where}: must be a table`)
		return
	end
	for key, value in values do
		if skip and table.find(skip, key) then
			continue
		end
		local kind = if type(key) == "string" then allowed[key] else nil
		if kind == nil then
			table.insert(errors, `{where}: key {tostring(key)} is not allowed`)
		elseif kind == "color" then
			if Events.parseHex(value) == nil then
				table.insert(errors, `{where}.{key}: not a #RRGGBB colour`)
			end
		elseif not isFinite(value) then
			table.insert(errors, `{where}.{key}: must be a finite number`)
		end
	end
end

local function checkOdds(errors: { string }, where: string, weights: { number }, ok: boolean)
	if not ok then
		return
	end
	local sum = 0
	for _, weight in weights do
		sum += weight
	end
	if math.abs(sum - 1) > 1e-9 then
		table.insert(errors, `{where}: weights sum to {sum}, not 1`)
	end
end

local function checkEvent(errors: { string }, event: any, config: any, seen: { [string]: boolean })
	local id = if type(event) == "table" then event.id else nil
	local where = `event {tostring(id)}`
	if type(event) ~= "table" then
		table.insert(errors, `{where}: not a table`)
		return
	end
	checkIdLike(errors, where, id)
	if type(id) == "string" then
		if seen[id] then
			table.insert(errors, `{where}: duplicate event id`)
		end
		seen[id] = true
	end
	if type(event.name) ~= "string" or event.name == "" then
		table.insert(errors, `{where}: name must be a non-empty string`)
	end
	if not (isFinite(event.startsAt) and isFinite(event.endsAt) and event.startsAt >= 0) then
		table.insert(errors, `{where}: startsAt and endsAt must be finite numbers >= 0`)
	elseif not (event.startsAt == 0 and event.endsAt == 0) then
		if not (event.startsAt < event.endsAt) then
			table.insert(errors, `{where}: window is reversed`)
		elseif event.endsAt - event.startsAt > config.maxWindowSeconds then
			table.insert(errors, `{where}: window is longer than maxWindowSeconds`)
		end
	end

	local lighting = event.lighting
	if type(lighting) ~= "table" then
		table.insert(errors, `{where}: lighting must be a table`)
	else
		checkValues(errors, `{where}.lighting`, lighting, Events.LIGHTING_KEYS, { "atmosphere", "sky" })
		if lighting.atmosphere ~= nil then
			checkValues(errors, `{where}.lighting.atmosphere`, lighting.atmosphere, Events.ATMOSPHERE_KEYS)
		end
		if lighting.sky ~= nil then
			checkValues(errors, `{where}.lighting.sky`, lighting.sky, Events.SKY_KEYS)
		end
	end

	local music = event.music
	if type(music) ~= "table" or not isCount(music.id) then
		table.insert(errors, `{where}: music.id must be a whole number >= 0`)
	elseif not (isFinite(music.volume) and music.volume >= 0 and music.volume <= 1) then
		table.insert(errors, `{where}: music.volume must be 0 to 1`)
	end

	local wisps = event.wisps
	if type(wisps) ~= "table" then
		table.insert(errors, `{where}: wisps must be a table`)
	else
		if type(wisps.spawnTag) ~= "string" or wisps.spawnTag == "" then
			table.insert(errors, `{where}: wisps.spawnTag must be a non-empty string`)
		end
		for _, key in { "spawnEverySeconds", "lifetimeSeconds", "pickupRange" } do
			if not (isFinite(wisps[key]) and wisps[key] > 0) then
				table.insert(errors, `{where}: wisps.{key} must be a number > 0`)
			end
		end
		if not (isPositiveInt(wisps.maxAlive) and wisps.maxAlive <= 20) then
			table.insert(errors, `{where}: wisps.maxAlive must be a whole number 1 to 20`)
		end
		local odds = wisps.odds
		local oddsOk = type(odds) == "table" and #odds > 0
		local weights, kinds = {}, {}
		if not oddsOk then
			table.insert(errors, `{where}: wisps.odds must be a non-empty list`)
		else
			for _, row in odds do
				local rowOk = type(row) == "table"
					and type(row.kind) == "string"
					and string.match(row.kind, Events.ID_PATTERN) ~= nil
					and isFinite(row.weight)
					and row.weight > 0
					and isPositiveInt(row.shards)
				if not rowOk then
					table.insert(errors, `{where}: a wisp odds row is malformed`)
					oddsOk = false
				else
					if kinds[row.kind] then
						table.insert(errors, `{where}: duplicate wisp kind {row.kind}`)
					end
					kinds[row.kind] = true
					table.insert(weights, row.weight)
				end
			end
		end
		checkOdds(errors, `{where}: wisps.odds`, weights, oddsOk)
	end

	local raidShards = event.raidShards
	if
		type(raidShards) ~= "table"
		or not isPositiveInt(raidShards.escape)
		or not isPositiveInt(raidShards.revengeEscape)
	then
		table.insert(errors, `{where}: raidShards escape and revengeEscape must be whole numbers >= 1`)
	end

	local shop = event.shop
	if type(shop) ~= "table" or #shop == 0 then
		table.insert(errors, `{where}: shop must be a non-empty list`)
		return
	end
	local items: { [string]: boolean } = {}
	for _, item in shop do
		local itemWhere = `{where} item {tostring(if type(item) == "table" then item.id else nil)}`
		if type(item) ~= "table" then
			table.insert(errors, `{itemWhere}: not a table`)
			continue
		end
		checkIdLike(errors, itemWhere, item.id)
		if type(item.id) == "string" then
			if items[item.id] then
				table.insert(errors, `{itemWhere}: duplicate item id`)
			end
			items[item.id] = true
		end
		if not isPositiveInt(item.price) then
			table.insert(errors, `{itemWhere}: price must be a whole number >= 1`)
		end
		if item.limitPerEvent ~= nil and not isPositiveInt(item.limitPerEvent) then
			table.insert(errors, `{itemWhere}: limitPerEvent must be a whole number >= 1`)
		end
		if item.kind == "egg" then
			local odds = item.mutationOdds
			local ok = type(odds) == "table" and #odds > 0
			local weights = {}
			if not ok then
				table.insert(errors, `{itemWhere}: an egg needs mutationOdds`)
			else
				for _, row in odds do
					if
						type(row) ~= "table"
						or type((Config.Mutations :: any)[row.mutation]) ~= "number"
						or not (isFinite(row.weight) and row.weight > 0)
					then
						table.insert(errors, `{itemWhere}: a mutationOdds row is malformed`)
						ok = false
					else
						table.insert(weights, row.weight)
					end
				end
			end
			checkOdds(errors, `{itemWhere}: mutationOdds`, weights, ok)
		elseif item.kind == "critter" then
			local species = if type(item.speciesId) == "string" then CritterCatalog.get(item.speciesId) else nil
			if species == nil or not species.eventOnly then
				table.insert(errors, `{itemWhere}: speciesId must be an eventOnly species`)
			end
		else
			table.insert(errors, `{itemWhere}: kind must be egg or critter`)
		end
	end
end

-- Every problem in `config` (Config.Events shape), as readable lines. Config.spec asserts it is empty.
function Events.validateConfig(config: any): { string }
	local errors: { string } = {}
	if type(config) ~= "table" then
		return { "Events config is not a table" }
	end
	for _, key in { "tickSeconds", "pickupCheckSeconds", "maxWindowSeconds" } do
		if not (isFinite(config[key]) and config[key] > 0) then
			table.insert(errors, `{key} must be a number > 0`)
		end
	end
	if not isPositiveInt(config.dailyShardCap) then
		table.insert(errors, "dailyShardCap must be a whole number >= 1")
	end
	if type(config.list) ~= "table" then
		table.insert(errors, "list must be a table")
		return errors
	end
	local seen: { [string]: boolean } = {}
	for _, event in config.list do
		checkEvent(errors, event, config, seen)
	end
	return errors
end

return Events
