--!strict
local expect = require("../lib/expect")
local Config = require("../../src/Shared/Config")
local Economy = require("../../src/Shared/Economy")
local CritterCatalog = require("../../src/Shared/CritterCatalog")
local Types = require("../../src/Shared/Types")
local Events = require("../../src/Shared/Events")
local source = require("../lib/source")

local tests = {}

-- The approved kill-switch contract (docs/contracts.md). Changing it is a contract change.
local EXPECTED_FLAGS = {
	raids = true,
	asyncRaids = false,
	purchases = false,
	trading = false,
	notifications = false,
}

tests["every kill switch exists with its launch default"] = function()
	for name, default in EXPECTED_FLAGS do
		expect.eq((Config.Flags :: any)[name], default, `Flags.{name}`)
	end
end

-- Flags whose committed value is not pinned here: the owner turns it on in the week-two publish.
local UNPINNED_FLAGS = { events = true }

tests["no unlisted flags and every flag is a boolean"] = function()
	for name, value in Config.Flags :: any do
		expect.truthy(EXPECTED_FLAGS[name] ~= nil or UNPINNED_FLAGS[name], `unexpected flag {name}`)
		expect.eq(type(value), "boolean", `Flags.{name}`)
	end
end

tests["flags are frozen so no service can flip one at runtime"] = function()
	expect.truthy(table.isfrozen(Config.Flags), "Config.Flags is frozen")
	expect.throws(function()
		(Config.Flags :: any).raids = false
	end)
end

-- Boosts: Robux-bought Glow multipliers (decision D-030) ----------------------------------------

-- The approved Config.Boosts keys (docs/contracts.md). Adding or removing one is a contract change.
local BOOST_KEYS = { "vipGlowBonus", "lanternNightGlowBonus", "lanternNightSeconds" }

tests["every boost value is present, finite and non-negative"] = function()
	for _, key in BOOST_KEYS do
		local value = (Config.Boosts :: any)[key]
		expect.eq(type(value), "number", `Boosts.{key}`)
		expect.truthy(value >= 0 and value < math.huge, `Boosts.{key} is finite and non-negative, got {value}`)
	end
end

tests["no unlisted boost keys"] = function()
	for key in Config.Boosts :: any do
		expect.truthy(table.find(BOOST_KEYS, key) ~= nil, `unexpected key Boosts.{key}`)
	end
end

tests["a Lantern Night lasts 15 minutes"] = function()
	expect.eq(Config.Boosts.lanternNightSeconds, 900, "Boosts.lanternNightSeconds")
end

tests["boosts are frozen so no service can change one at runtime"] = function()
	expect.truthy(table.isfrozen(Config.Boosts), "Config.Boosts is frozen")
	expect.throws(function()
		(Config.Boosts :: any).vipGlowBonus = 10
	end)
end

-- Economy.eggMaxTier (decision D-003) -----------------------------------------------------------

tests["eggMaxTier is a tier eggs can hatch"] = function()
	local found = false
	for _, entry in Config.EggOdds do
		found = found or entry.tier == Config.Economy.eggMaxTier
	end
	expect.truthy(found, `eggMaxTier {Config.Economy.eggMaxTier} is in EggOdds`)
end

tests["eggMaxTier is Mythic from Phase 2 and Secret never hatches from an egg"] = function()
	expect.eq(Config.Economy.eggMaxTier, "Mythic", "Phase 2 raised the cap (D-003, P2.4)")
	for _, entry in Config.EggOdds do
		expect.truthy(entry.tier ~= "Secret", "Secret critters are event-only, never in EggOdds")
	end
end

-- Rolls `cap` over a fine grid and checks every tier against `expected` (and nothing above the cap).
local function checkCappedOdds(cap: Types.Tier, expected: { [string]: number })
	local capRank = CritterCatalog.tierRank(cap)
	local steps = 100_000
	local counts: { [string]: number } = {}
	for i = 0, steps - 1 do
		local tier = Economy.rollTierUpTo((i + 0.5) / steps, cap)
		counts[tier] = (counts[tier] or 0) + 1
	end
	for _, roll in { 0, 1 - 1e-12 } do
		expect.truthy(CritterCatalog.tierRank(Economy.rollTierUpTo(roll, cap)) <= capRank, `roll {roll}`)
	end
	for tier in counts do
		expect.truthy(CritterCatalog.tierRank(tier :: Types.Tier) <= capRank, `{tier} is above the cap`)
	end
	for tier, share in expected do
		expect.near((counts[tier] or 0) / steps, share, 1e-3, tier)
	end
end

tests["the Config cap hatches at the published EggOdds weights and never above Mythic"] = function()
	local expected: { [string]: number } = {}
	for _, entry in Config.EggOdds do
		expected[entry.tier] = entry.weight
	end
	checkCappedOdds(Config.Economy.eggMaxTier :: Types.Tier, expected)
end

tests["an Uncommon cap still renormalizes to Common 0.6875 / Uncommon 0.3125"] = function()
	checkCappedOdds("Uncommon", { Common = 0.6875, Uncommon = 0.3125 })
end

-- Night events (F23) ---------------------------------------------------------------------------

tests["Config.Events passes Events.validateConfig"] = function()
	local errors = Events.validateConfig(Config.Events)
	expect.eq(table.concat(errors, "; "), "", "no errors")
end

tests["every Config.Events row has a permanent id and unique shop ids"] = function()
	local seen: { [string]: boolean } = {}
	for _, event in (Config.Events :: any).list do
		expect.truthy(string.match(event.id, "^[a-z0-9_]+$") and #event.id <= 32, `event id {event.id}`)
		expect.falsy(seen[event.id], "unique event id")
		seen[event.id] = true
		local items: { [string]: boolean } = {}
		for _, item in event.shop do
			expect.truthy(string.match(item.id, "^[a-z0-9_]+$") and #item.id <= 32, `item id {item.id}`)
			expect.falsy(items[item.id], "unique item id")
			items[item.id] = true
		end
	end
end

tests["the committed Haunted Moon row is unscheduled (0/0) and its music id is the approved one"] = function()
	local row = (Config.Events :: any).list[1]
	expect.eq(row.startsAt, 0, "startsAt")
	expect.eq(row.endsAt, 0, "endsAt")
	expect.eq(row.music.id, 1840868658, "music id")
	expect.eq(Events.activeEvent(Config.Events :: any, 1_800_000_000), nil, "never active while 0/0")
end

tests["every non-zero event music id is an approved row in assets/LEDGER.md"] = function()
	local ledger = source.read("assets/LEDGER.md")
	for _, event in (Config.Events :: any).list do
		local id = event.music.id
		if id ~= 0 then
			local found = false
			for line in string.gmatch(ledger, "[^\n]+") do
				if
					string.find(line, tostring(id), 1, true) and string.find(string.lower(line), "approved", 1, true)
				then
					found = true
				end
			end
			expect.truthy(found, `music id {id} of {event.id} is approved in assets/LEDGER.md`)
		end
	end
end

tests["validateConfig catches the bad data it exists for"] = function()
	local function clone(): any
		local function copy(value: any): any
			if type(value) ~= "table" then
				return value
			end
			local out = {}
			for k, v in value do
				out[k] = copy(v)
			end
			return out
		end
		return copy(Config.Events)
	end
	local function bad(change: (any) -> ()): number
		local config = clone()
		change(config)
		return #Events.validateConfig(config)
	end
	expect.eq(bad(function() end), 0, "unchanged is clean")
	expect.truthy(bad(function(c)
		c.list[1].wisps.odds[1].weight = 0.5
	end) > 0, "odds not summing to 1")
	expect.truthy(bad(function(c)
		c.list[1].lighting.Bogus = 1
	end) > 0, "a key off the allowlist")
	expect.truthy(bad(function(c)
		c.list[1].lighting.Ambient = "purple"
	end) > 0, "a colour that does not parse")
	expect.truthy(bad(function(c)
		c.list[1].shop[1].price = 0
	end) > 0, "a zero price")
	expect.truthy(bad(function(c)
		c.list[1].shop[1].price = 60.5
	end) > 0, "a fractional price")
	expect.truthy(bad(function(c)
		c.list[1].shop[1].mutationOdds[1].mutation = "Cursed"
	end) > 0, "a bad mutation")
	expect.truthy(bad(function(c)
		c.list[1].shop[2].speciesId = "dusk_mouse"
	end) > 0, "a critter that is not eventOnly")
	expect.truthy(bad(function(c)
		c.list[1].id = "Bad Id"
	end) > 0, "a bad event id")
	expect.truthy(bad(function(c)
		table.insert(c.list, clone().list[1])
	end) > 0, "a duplicate event id")
	expect.truthy(bad(function(c)
		c.list[1].startsAt = 10
		c.list[1].endsAt = 5
	end) > 0, "a reversed window")
	expect.truthy(bad(function(c)
		c.list[1].startsAt = 10
		c.list[1].endsAt = 10 + 8 * 86400
	end) > 0, "a window over the max")
	expect.truthy(bad(function(c)
		c.dailyShardCap = -1
	end) > 0, "a negative cap")
end

return tests
