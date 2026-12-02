--!strict
local expect = require("../lib/expect")
local rngLib = require("../lib/rng")
local Config = require("../../src/Shared/Config")
local CritterCatalog = require("../../src/Shared/CritterCatalog")
local Events = require("../../src/Shared/Events")
local Profile = require("../../src/Shared/Profile")
local Types = require("../../src/Shared/Types")

local DAY = 86400
local CONFIG: Events.EventsConfig = Config.Events :: any
local MOON: Events.Event = CONFIG.list[1]
local START = 1_800_000_000 - 1_800_000_000 % DAY + 22 * 3600 -- a Friday-ish 22:00 UTC
local WINDOW_END = START + 54 * 3600
local NOW = START + 3600
-- The committed row has no window. Tests open it with withWindow, as the Studio clock does.
local OPEN: Events.Event = Events.withWindow(MOON, START, WINDOW_END)

local function newProfile(shards: number?): Types.PlayerProfile
	local profile = Profile.new(1, START - 30 * DAY)
	if shards then
		(profile :: any).moonShards = shards
	end
	return profile
end

local function rollsFor(uid: string, tier: number?, species: number?, mutation: number?): Events.BuyRolls
	return {
		uid = uid,
		tierRoll = tier or 0,
		speciesRoll = species or 0,
		mutationRoll = mutation or 0,
		maxTier = Config.Economy.eggMaxTier :: Types.Tier,
	}
end

local function deepEqual(a: any, b: any): boolean
	if type(a) ~= type(b) then
		return false
	end
	if type(a) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not deepEqual(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

local tests = {}

-- Windows ---------------------------------------------------------------------------------------

tests["the window is startsAt <= now < endsAt, end exclusive"] = function()
	local config =
		{ tickSeconds = 1, pickupCheckSeconds = 0.2, maxWindowSeconds = 7 * DAY, dailyShardCap = 600, list = { OPEN } }
	expect.eq(Events.activeEvent(config :: any, START - 1), nil, "before")
	expect.eq(Events.activeEvent(config :: any, START), OPEN, "the first second")
	expect.eq(Events.activeEvent(config :: any, WINDOW_END - 1), OPEN, "the last second")
	expect.eq(Events.activeEvent(config :: any, WINDOW_END), nil, "end is exclusive")
end

tests["a bad window counts as off: 0/0, reversed, NaN, text, too long"] = function()
	local function with(startsAt: any, endsAt: any): any
		local row: any = table.clone(MOON)
		row.startsAt, row.endsAt = startsAt, endsAt
		return { maxWindowSeconds = 7 * DAY, list = { row } }
	end
	expect.eq(Events.activeEvent(with(0, 0), NOW), nil, "0/0")
	expect.eq(Events.activeEvent(with(START + 10, START), NOW), nil, "reversed")
	expect.eq(Events.activeEvent(with(0 / 0, START + DAY), NOW), nil, "NaN start")
	expect.eq(Events.activeEvent(with(START, 0 / 0), NOW), nil, "NaN end")
	expect.eq(Events.activeEvent(with("a", "b"), NOW), nil, "text")
	expect.eq(Events.activeEvent(with(START, math.huge), NOW), nil, "infinite end")
	expect.eq(Events.activeEvent(with(START, START + 8 * DAY), NOW), nil, "longer than maxWindowSeconds")
	expect.truthy(Events.activeEvent(with(START, START + 7 * DAY), NOW), "exactly maxWindowSeconds is fine")
	expect.eq(Events.activeEvent(with(START, START + DAY), 0 / 0), nil, "a NaN now")
	expect.eq(Events.activeEvent(with(START, START + DAY), "x" :: any), nil, "a text now")
end

tests["the first of two open events wins, and a bad first row is skipped"] = function()
	local first: any = Events.withWindow(MOON, START, WINDOW_END)
	local second: any = table.clone(MOON)
	second.id = "other"
	second.startsAt, second.endsAt = START, WINDOW_END
	local bad: any = table.clone(MOON)
	bad.id = "bad"
	bad.startsAt, bad.endsAt = 5, 1
	local config: any = { maxWindowSeconds = 7 * DAY, list = { first, second } }
	expect.eq(Events.activeEvent(config, NOW).id, MOON.id, "the first")
	config = { maxWindowSeconds = 7 * DAY, list = { bad, second } }
	expect.eq(Events.activeEvent(config, NOW).id, "other", "the bad row is off")
end

tests["withWindow is a frozen copy and leaves the original alone"] = function()
	expect.truthy(table.isfrozen(OPEN), "frozen")
	expect.eq(MOON.startsAt, 0, "the Config row is untouched")
	expect.eq(OPEN.id, MOON.id, "same id")
	expect.eq(OPEN.startsAt, START)
end

-- Odds and rolls -----------------------------------------------------------------------------------

tests["every Config event's odds sum to 1"] = function()
	for _, event in CONFIG.list do
		local wisps = 0
		for _, row in event.wisps.odds do
			wisps += row.weight
		end
		expect.near(wisps, 1, 1e-9, `{event.id} wisp odds`)
		for _, item in event.shop do
			if item.mutationOdds then
				local total = 0
				for _, row in item.mutationOdds do
					total += row.weight
				end
				expect.near(total, 1, 1e-9, `{item.id} mutation odds`)
			end
		end
	end
end

tests["wisp rolls land on the cumulative boundaries"] = function()
	local odds = MOON.wisps.odds
	expect.eq((Events.rollWisp(odds, 0) :: any).kind, "Faint", "0")
	expect.eq((Events.rollWisp(odds, 0.7499) :: any).kind, "Faint", "just under 0.75")
	expect.eq((Events.rollWisp(odds, 0.75) :: any).kind, "Bright", "0.75")
	expect.eq((Events.rollWisp(odds, 0.9499) :: any).kind, "Bright", "just under 0.95")
	expect.eq((Events.rollWisp(odds, 0.95) :: any).kind, "Haunted", "0.95")
	expect.eq((Events.rollWisp(odds, 1 - 1e-12) :: any).kind, "Haunted", "1 - eps")
end

tests["a NaN, negative, text or too-large roll is clamped into range"] = function()
	local odds = MOON.wisps.odds
	expect.eq((Events.rollWisp(odds, 0 / 0) :: any).kind, "Faint", "NaN")
	expect.eq((Events.rollWisp(odds, -1) :: any).kind, "Faint", "-1")
	expect.eq((Events.rollWisp(odds, -math.huge) :: any).kind, "Faint", "-inf")
	expect.eq((Events.rollWisp(odds, "x" :: any) :: any).kind, "Faint", "text")
	expect.eq((Events.rollWisp(odds, 1) :: any).kind, "Haunted", "1")
	expect.eq((Events.rollWisp(odds, 5) :: any).kind, "Haunted", "5")
	expect.eq((Events.rollWisp(odds, math.huge) :: any).kind, "Haunted", "inf")
	expect.eq(Events.rollWisp({}, 0.5), nil, "no odds")
end

tests["100,000 seeded wisp and mutation rolls land within 1% of each weight"] = function()
	local rng = rngLib.new(23_023)
	local wisps: { [string]: number } = {}
	local mutations: { [string]: number } = {}
	local item = MOON.shop[1]
	local steps = 100_000
	for _ = 1, steps do
		local kind = (Events.rollWisp(MOON.wisps.odds, rng.next()) :: any).kind
		wisps[kind] = (wisps[kind] or 0) + 1
		local mutation = Events.rollMutation(item.mutationOdds :: any, rng.next())
		mutations[mutation] = (mutations[mutation] or 0) + 1
	end
	for _, row in MOON.wisps.odds do
		expect.near((wisps[row.kind] or 0) / steps, row.weight, 0.01, `wisp {row.kind}`)
	end
	for _, row in item.mutationOdds :: any do
		expect.near((mutations[row.mutation] or 0) / steps, row.weight, 0.01, `mutation {row.mutation}`)
	end
end

-- The wallet and the cap ---------------------------------------------------------------------------------

tests["a grant adds to the wallet and counts today"] = function()
	local profile = newProfile()
	expect.eq(Events.grantShards(profile, 5, NOW, 600), 5)
	expect.eq(Events.shards(profile), 5)
	expect.eq(Events.shardsToday(profile, NOW), 5)
	expect.eq(Events.grantShards(profile, 3, NOW, 600), 3)
	expect.eq(Events.shards(profile), 8)
	expect.eq(Events.shardsToday(profile, NOW), 8)
end

tests["the daily cap grants the part that fits, then nothing"] = function()
	local profile = newProfile()
	expect.eq(Events.grantShards(profile, 595, NOW, 600), 595)
	expect.eq(Events.grantShards(profile, 10, NOW, 600), 5, "partial at the edge")
	expect.eq(Events.shards(profile), 600)
	expect.eq(Events.grantShards(profile, 1, NOW, 600), 0, "capped")
	expect.eq(Events.shards(profile), 600, "never above the cap")
	expect.eq(Events.shardsToday(profile, NOW), 600)
end

tests["the cap resets at UTC midnight"] = function()
	local profile = newProfile()
	local midnight = (math.floor(NOW / DAY) + 1) * DAY
	expect.eq(Events.grantShards(profile, 600, midnight - 30, 600), 600)
	expect.eq(Events.grantShards(profile, 1, midnight - 1, 600), 0, "still capped at 23:59:59")
	expect.eq(Events.shardsToday(profile, midnight), 0, "a new day reads 0")
	expect.eq(Events.grantShards(profile, 10, midnight, 600), 10, "granted at 00:00:00")
	expect.eq(Events.shards(profile), 610, "the wallet keeps leftovers")
	expect.eq(Events.shardsToday(profile, midnight), 10)
end

tests["NaN, negative, infinite, fractional and text amounts grant 0 and write nothing"] = function()
	local bad: { any } = { 0 / 0, -5, 0, math.huge, -math.huge, 1.5, "10", {}, true }
	for _, amount in bad do
		local profile = newProfile(7)
		local before = deepCopy(profile)
		expect.eq(Events.grantShards(profile, amount, NOW, 600), 0, `amount {tostring(amount)}`)
		expect.truthy(deepEqual(profile, before), `no write for {tostring(amount)}`)
	end
	for _, cap in { 0 / 0, 0, -1, 1.5, math.huge } :: { any } do
		local profile = newProfile()
		expect.eq(Events.grantShards(profile, 5, NOW, cap), 0, `cap {tostring(cap)}`)
		expect.eq((profile :: any).moonShards, nil, "no write")
	end
	for _, now in { 0 / 0, math.huge, -1, "x" } :: { any } do
		local profile = newProfile()
		expect.eq(Events.grantShards(profile, 5, now, 600), 0, `now {tostring(now)}`)
	end
end

tests["corrupt stored values read as 0"] = function()
	local profile: any = newProfile()
	for _, value in { 0 / 0, -3, math.huge, 2.5, "9", {}, true } :: { any } do
		profile.moonShards = value
		expect.eq(Events.shards(profile), 0, `moonShards {tostring(value)}`)
		profile.eventBuys = { ["haunted_moon_1/midnight_mew"] = value }
		expect.eq(Events.bought(profile, "haunted_moon_1", "midnight_mew"), 0, `eventBuys {tostring(value)}`)
		profile.eventShardsToday = { day = Events.dayOf(NOW), amount = value }
		expect.eq(Events.shardsToday(profile, NOW), 0, `eventShardsToday {tostring(value)}`)
	end
	profile.eventBuys = "oops"
	expect.eq(Events.bought(profile, "x", "y"), 0, "eventBuys not a table")
	profile.eventShardsToday = 5
	expect.eq(Events.shardsToday(profile, NOW), 0, "eventShardsToday not a table")
	-- A grant on a corrupt wallet starts again from 0 instead of throwing.
	profile.moonShards = 0 / 0
	profile.eventShardsToday = nil
	expect.eq(Events.grantShards(profile, 4, NOW, 600), 4)
	expect.eq(profile.moonShards, 4)
end

tests["an old save without the fields works, and Profile.new sets none"] = function()
	local fresh: any = Profile.new(9, START)
	expect.eq(fresh.moonShards, nil)
	expect.eq(fresh.eventBuys, nil)
	expect.eq(fresh.eventShardsToday, nil)
	expect.eq(Events.shards(fresh), 0)
	expect.eq(Events.bought(fresh, "haunted_moon_1", "moon_egg"), 0)
	expect.eq(Events.shardsToday(fresh, NOW), 0)
	local state = Events.state(fresh, OPEN, NOW, CONFIG)
	expect.eq(state.shards, 0)
	expect.truthy(state.active)
	local ok, reason = Events.canBuy(fresh, OPEN, "moon_egg", NOW)
	expect.eq(ok, false)
	expect.eq(reason, "NotEnoughShards")
end

-- The shop ---------------------------------------------------------------------------------------------

tests["a Moon Egg at the exact balance succeeds, one short is refused"] = function()
	local profile = newProfile(60)
	local critter, reason = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor("a"))
	expect.truthy(critter, tostring(reason))
	expect.eq(Events.shards(profile), 0, "debited")
	expect.eq(Events.bought(profile, "haunted_moon_1", "moon_egg"), 1)
	expect.eq(profile.critters.a, critter)
	expect.eq((critter :: any).placement, "Inventory")

	local short = newProfile(59)
	local before = deepCopy(short)
	local none, why = Events.buy(short, OPEN, "moon_egg", NOW, rollsFor("b"))
	expect.eq(none, nil)
	expect.eq(why, "NotEnoughShards")
	expect.truthy(deepEqual(short, before), "a refused buy leaves the profile deep-equal")
end

tests["the Mew costs 400, is fixed, and a second buy hits Limit even after the first is gone"] = function()
	local profile = newProfile(900)
	local critter, reason = Events.buy(profile, OPEN, "midnight_mew", NOW, rollsFor("mew1"))
	expect.truthy(critter, tostring(reason))
	expect.eq((critter :: any).speciesId, "midnight_mew")
	expect.eq((critter :: any).mutation, "None")
	expect.eq(Events.shards(profile), 500)
	profile.critters.mew1 = nil -- stolen, traded away, anything
	local again, why = Events.buy(profile, OPEN, "midnight_mew", NOW, rollsFor("mew2"))
	expect.eq(again, nil)
	expect.eq(why, "Limit")
	expect.eq(Events.shards(profile), 500, "nothing spent")
	expect.eq(profile.critters.mew2, nil)
end

tests["a uid collision, a bad uid and a closed window are refused with nothing written"] = function()
	local profile = newProfile(500)
	profile.critters.taken =
		{ uid = "taken", speciesId = "dusk_mouse", mutation = "None", placement = "Inventory", acquiredAt = 0 }
	local before = deepCopy(profile)
	local _, reason = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor("taken"))
	expect.eq(reason, "UidTaken")
	local _, bad = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor(""))
	expect.eq(bad, "BadRolls")
	local _, closed = Events.buy(profile, OPEN, "moon_egg", WINDOW_END, rollsFor("c"))
	expect.eq(closed, "NoEvent", "end is exclusive")
	local _, early = Events.buy(profile, OPEN, "moon_egg", START - 1, rollsFor("c"))
	expect.eq(early, "NoEvent")
	local _, none = Events.buy(profile, nil, "moon_egg", NOW, rollsFor("c"))
	expect.eq(none, "NoEvent")
	local _, unknown = Events.buy(profile, OPEN, "nope", NOW, rollsFor("c"))
	expect.eq(unknown, "UnknownItem")
	local _, number = Events.buy(profile, OPEN, 5 :: any, NOW, rollsFor("c"))
	expect.eq(number, "UnknownItem")
	expect.truthy(deepEqual(profile, before), "nothing written by any refusal")
end

tests["a bad price in data is refused and never goes negative"] = function()
	for _, price in { 0, -5, 1.5, 0 / 0, math.huge } :: { any } do
		local row: any = table.clone(MOON.shop[1])
		row.price = price
		local event: any = table.clone(OPEN)
		event.shop = { row }
		local profile = newProfile(1000)
		local before = deepCopy(profile)
		local critter, reason = Events.buy(profile, event, "moon_egg", NOW, rollsFor("p"))
		expect.eq(critter, nil, `price {tostring(price)}`)
		expect.eq(reason, "UnknownItem")
		expect.truthy(deepEqual(profile, before), "no write")
	end
end

tests["a Moon Egg never yields an event-only species or a tier above eggMaxTier"] = function()
	local rng = rngLib.new(99)
	local maxRank = CritterCatalog.tierRank(Config.Economy.eggMaxTier :: Types.Tier)
	for roll = 1, 3000 do
		local profile = newProfile(60)
		local critter =
			Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor(`e{roll}`, rng.next(), rng.next(), rng.next()))
		local species = CritterCatalog.get((critter :: any).speciesId)
		expect.truthy(species, "a real species")
		expect.falsy((species :: any).eventOnly, "never event-only")
		expect.truthy(CritterCatalog.tierRank((species :: any).tier) <= maxRank, "never above the cap")
	end
	-- Extreme and bad rolls too.
	for _, roll in { 0, 0.999999, 1, 2, -1, 0 / 0, math.huge } :: { any } do
		local profile = newProfile(60)
		local critter, reason = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor("x", roll, roll, roll))
		expect.truthy(critter, `roll {tostring(roll)}: {tostring(reason)}`)
		expect.falsy(CritterCatalog.get((critter :: any).speciesId).eventOnly)
	end
end

tests["a Moon Egg's mutation follows its roll"] = function()
	local profile = newProfile(300)
	local first = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor("m1", 0, 0, 0))
	expect.eq((first :: any).mutation, "None")
	local golden = Events.buy(profile, OPEN, "moon_egg", NOW, rollsFor("m2", 0, 0, 0.995))
	expect.eq((golden :: any).mutation, "Golden")
end

tests["the Mew is refused when its species is not event-only or missing"] = function()
	local row: any = table.clone(MOON.shop[2])
	row.speciesId = "dusk_mouse"
	local event: any = table.clone(OPEN)
	event.shop = { row }
	local profile = newProfile(1000)
	local _, reason = Events.buy(profile, event, "midnight_mew", NOW, rollsFor("z"))
	expect.eq(reason, "UnknownItem")
	row.speciesId = "no_such_species"
	local _, missing = Events.buy(profile, event, "midnight_mew", NOW, rollsFor("z"))
	expect.eq(missing, "UnknownItem")
	expect.eq(Events.shards(profile), 1000)
end

-- State -----------------------------------------------------------------------------------------------------

tests["state reports odds and prices from the same rows the rolls use"] = function()
	local profile = newProfile(130)
	Events.grantShards(profile, 20, NOW, 600)
	local state = Events.state(profile, OPEN, NOW, CONFIG)
	expect.truthy(state.active)
	expect.eq(state.eventId, "haunted_moon_1")
	expect.eq(state.endsAt, WINDOW_END)
	expect.eq(state.shards, 150)
	expect.eq(state.shardsToday, 20)
	expect.eq(state.dailyCap, 600)
	local chance = 0
	for _, row in state.wispOdds :: any do
		chance += row.chance
	end
	expect.near(chance, 1, 1e-9, "wisp chances sum to 1")
	local egg = (state.shop :: any)[1]
	expect.eq(egg.id, "moon_egg")
	expect.eq(egg.price, 60)
	expect.eq(egg.bought, 0)
	local tiers, mutations = 0, 0
	for _, row in egg.tierOdds do
		tiers += row.chance
	end
	for _, row in egg.mutationOdds do
		mutations += row.chance
	end
	expect.near(tiers, 1, 1e-9, "tier odds")
	expect.near(mutations, 1, 1e-9, "mutation odds")
	local mew = (state.shop :: any)[2]
	expect.eq(mew.limit, 1)
	expect.eq(mew.speciesId, "midnight_mew")
	expect.eq(mew.tierOdds, nil, "a fixed purchase shows no odds")

	local closed = Events.state(profile, OPEN, WINDOW_END, CONFIG)
	expect.eq(closed.active, false)
	expect.eq(closed.shards, 150, "leftovers always show")
	expect.eq(closed.shop, nil)
	expect.eq(Events.state(profile, nil, NOW, CONFIG).active, false)
end

-- Property run ----------------------------------------------------------------------------------------------

tests["1,000 random grant and buy sequences: never negative or NaN, granted equals spent plus held"] = function()
	local rng = rngLib.new(20_231_201)
	local long = Events.withWindow(MOON, START - 1, START + 100 * DAY) -- open for the whole run
	for run = 1, 1000 do
		local profile = newProfile()
		local granted, spent = 0, 0
		local clock = START
		for step = 1, 40 do
			clock += rng.int(0, 6 * 3600)
			local action = rng.int(1, 4)
			if action <= 2 then
				local amount = ({ 1, 3, 10, 5, 8, 0, -4, 2.5, 0 / 0, 600 } :: { any })[rng.int(1, 10)]
				granted += Events.grantShards(profile, amount, clock, 600)
			else
				local itemId = ({ "moon_egg", "midnight_mew", "bogus" })[rng.int(1, 3)]
				local item = if itemId == "moon_egg"
					then MOON.shop[1]
					elseif itemId == "midnight_mew" then MOON.shop[2]
					else nil
				local critter = Events.buy(
					profile,
					long,
					itemId,
					clock,
					rollsFor(`r{run}s{step}`, rng.next(), rng.next(), rng.next())
				)
				if critter and item then
					spent += item.price
				end
			end
			local held = Events.shards(profile)
			expect.truthy(held == held and held >= 0, "balance is a number >= 0")
			expect.eq(granted, spent + held, "granted = spent + held")
			expect.truthy(Events.bought(profile, "haunted_moon_1", "midnight_mew") <= 1, "one Mew at most")
		end
	end
end

tests["validateConfig is clean for the real Config.Events"] = function()
	expect.eq(#Events.validateConfig(CONFIG), 0)
end

return tests
