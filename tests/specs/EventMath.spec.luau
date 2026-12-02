--!strict
local expect = require("../lib/expect")
local EventMath = require("../../src/Client/Hud/EventMath")

local tests = {}

local function goodState(): any
	return {
		active = true,
		shards = 70,
		eventId = "e1",
		name = "Haunted Moon",
		endsAt = 1000,
		shardsToday = 5,
		dailyCap = 600,
		wispOdds = { { kind = "Faint", chance = 0.75, shards = 1 }, { kind = "Bright", chance = 0.25, shards = 3 } },
		shop = {
			{
				id = "moon_egg",
				kind = "egg",
				price = 60,
				bought = 0,
				tierOdds = { { tier = "Common", chance = 1 } },
				mutationOdds = { { mutation = "None", chance = 1 } },
			},
			{ id = "mew", kind = "critter", price = 400, limit = 1, bought = 0, speciesId = "midnight_mew" },
		},
	}
end

tests["sanitize keeps a good active state and drops junk"] = function()
	local s = EventMath.sanitize(goodState())
	expect.truthy(s, "state")
	expect.eq((s :: any).shop[2].limit, 1, "limit kept")
	expect.eq((s :: any).wispOdds[1].shards, 1, "wisp shards")
	expect.eq(EventMath.sanitize(nil), nil, "nil")
	expect.eq(EventMath.sanitize({ active = "yes" }), nil, "wrong type")
	local bad = goodState()
	bad.name = nil
	expect.eq(EventMath.sanitize(bad), nil, "active needs a name")
end

tests["an inactive state keeps only the balance"] = function()
	local s = EventMath.sanitize({ active = false, shards = 12.9, shop = { { id = "x" } } })
	expect.eq((s :: any).shards, 12, "floored")
	expect.eq((s :: any).shop, nil, "no shop")
	expect.eq((EventMath.sanitize({ active = false, shards = -4 }) :: any).shards, 0, "negative becomes 0")
	expect.eq((EventMath.sanitize({ active = false, shards = 0 / 0 }) :: any).shards, 0, "NaN becomes 0")
end

tests["a malformed odds table is dropped whole and bad rows are skipped"] = function()
	local s = goodState()
	s.wispOdds = { { kind = "Faint", chance = "lots", shards = 1 } }
	s.shop[1].tierOdds = { { tier = 5, chance = 0.5 } }
	s.shop[3] = { id = 7, price = 1, kind = "egg" }
	local out = EventMath.sanitize(s) :: any
	expect.eq(out.wispOdds, nil, "wisps dropped")
	expect.eq(out.shop[1].tierOdds, nil, "tiers dropped")
	expect.eq(#out.shop, 2, "bad row skipped")
end

tests["live hides the pill once the end has passed by the grace"] = function()
	local s = EventMath.sanitize(goodState())
	expect.eq(EventMath.live(s, 999), true, "before the end")
	expect.eq(EventMath.live(s, 1003), true, "inside the grace")
	expect.eq(EventMath.live(s, 1005), false, "past the grace")
	expect.eq(EventMath.live(nil, 0), false, "no state")
	expect.eq(EventMath.live({ active = false, shards = 0 }, 0), false, "inactive")
end

tests["countdown shows two units at most"] = function()
	expect.eq(EventMath.countdown(100000 + 2 * 86400 + 4 * 3600 + 59, 100000), "2d 4h", "days")
	expect.eq(EventMath.countdown(3 * 3600 + 20 * 60 + 5, 0), "3h 20m", "hours")
	expect.eq(EventMath.countdown(12 * 60 + 5, 0), "12m 05s", "minutes")
	expect.eq(EventMath.countdown(45, 0), "45s", "seconds")
	expect.eq(EventMath.countdown(10, 20), "Ending", "past")
	expect.eq(EventMath.countdown(nil, 0), "", "no end")
end

tests["buy view: sold out beats need, need counts the gap"] = function()
	local s = EventMath.sanitize(goodState()) :: any
	local egg, mew = s.shop[1], s.shop[2]
	expect.eq(EventMath.buyView(egg, 60).kind, "buy", "exact price buys")
	expect.eq(EventMath.buyView(egg, 60).enabled, true, "enabled")
	local need = EventMath.buyView(egg, 45)
	expect.eq(need.kind, "need", "short")
	expect.eq(need.need, 15, "gap")
	expect.eq(need.enabled, false, "disabled")
	mew.bought = 1
	expect.eq(EventMath.buyView(mew, 0).kind, "soldOut", "sold out even with no shards")
	expect.eq(EventMath.buyView(mew, 9999).kind, "soldOut", "sold out with shards")
	egg.bought = 50
	expect.eq(EventMath.buyView(egg, 60).kind, "buy", "no limit never sells out")
end

tests["every server refusal reason has a plain-words key"] = function()
	for _, r in { "SwitchedOff", "NoEvent", "UnknownItem", "NotEnoughShards", "Limit", "NotLoaded" } do
		expect.truthy(EventMath.reasonKey(r) ~= "eventErrOther", r)
	end
	expect.eq(EventMath.reasonKey("Weird"), "eventErrOther", "unknown")
	expect.eq(EventMath.reasonKey(nil), "eventErrOther", "nil")
end

tests["humanize and shard count"] = function()
	expect.eq(EventMath.humanize("moon_egg"), "Moon Egg", "two words")
	expect.eq(EventMath.humanize("mew"), "Mew", "one word")
	expect.eq(EventMath.shardCount(1, "shard", "shards"), "1 shard", "one")
	expect.eq(EventMath.shardCount(10, "shard", "shards"), "10 shards", "many")
end

return tests
