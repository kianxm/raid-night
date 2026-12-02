--!strict
--[[
	FlagRules (F22): live values lower committed flags and never raise them; read failures keep
	the last good values and back off; FlagService is the only reader of Config.Flags.
]]

local expect = require("../lib/expect")
local rngLib = require("../lib/rng")
local Config = require("../../src/Shared/Config")
local FlagRules = require("../../src/Shared/FlagRules")
local Escrow = require("../../src/Shared/Escrow")

local COMMITTED = { raids = true, asyncRaids = false, purchases = false, trading = false, notifications = false }

local tests = {}

tests["keys use the prefix"] = function()
	expect.eq(FlagRules.keyFor("raids"), "flag_raids", "key")
end

tests["no live values give the committed flags, frozen"] = function()
	local effective, ignored = FlagRules.resolve(COMMITTED, nil)
	expect.eq(effective.raids, true, "raids")
	expect.eq(effective.purchases, false, "purchases")
	expect.eq(#ignored, 0, "ignored")
	expect.truthy(table.isfrozen(effective), "frozen")
end

tests["a live false lowers a flag"] = function()
	local effective = FlagRules.resolve(COMMITTED, { raids = false })
	expect.eq(effective.raids, false, "raids off")
end

tests["a live true never raises a committed-off flag"] = function()
	local effective = FlagRules.resolve(COMMITTED, { purchases = true, asyncRaids = true, notifications = true })
	expect.eq(effective.purchases, false, "purchases")
	expect.eq(effective.asyncRaids, false, "asyncRaids")
	expect.eq(effective.notifications, false, "notifications")
end

tests["wrong types and unknown names are ignored and listed"] = function()
	local effective, ignored = FlagRules.resolve(COMMITTED, { raids = "false", purchases = 0, bogus = false })
	expect.eq(effective.raids, true, "string false does not lower")
	expect.eq(table.concat(ignored, ","), "bogus,purchases,raids", "ignored list")
	expect.eq(effective.bogus, nil, "no unknown key added")
end

tests["apply reports changes and goes back on when the live value is removed"] = function()
	local state = FlagRules.new(COMMITTED)
	local changed
	state, changed = FlagRules.apply(state, { ok = true, live = { raids = false } }, 10)
	expect.eq(table.concat(changed, ","), "raids", "changed")
	expect.eq(state.effective.raids, false, "off")
	expect.eq(state.loadedAt, 10, "loadedAt")
	state, changed = FlagRules.apply(state, { ok = true, live = {} }, 20)
	expect.eq(table.concat(changed, ","), "raids", "back on")
	expect.eq(state.effective.raids, true, "on again")
	state, changed = FlagRules.apply(state, { ok = true, live = {} }, 30)
	expect.eq(#changed, 0, "no change")
end

tests["a failed read keeps the last good flags and backs off"] = function()
	local state = FlagRules.new(COMMITTED)
	state = FlagRules.apply(state, { ok = true, live = { raids = false } }, 10)
	local changed
	state, changed = FlagRules.apply(state, { ok = false }, 20)
	expect.eq(#changed, 0, "no change")
	expect.eq(state.effective.raids, false, "error never re-enables")
	expect.eq(state.failures, 1, "failures")
	expect.eq(state.nextRetryAt, 25, "retry in 5 s")
	state = FlagRules.apply(state, { ok = true, live = { raids = false } }, 30)
	expect.eq(state.failures, 0, "reset")
end

tests["retry delays double and cap"] = function()
	local want = { 5, 10, 20, 40, 60, 60 }
	for i, seconds in want do
		expect.eq(FlagRules.retryDelay(i), seconds, `failure {i}`)
	end
end

tests["a flag switched off refuses new transfers"] = function()
	local off = FlagRules.resolve(COMMITTED, { raids = false })
	local ok = Escrow.canStartTransfer({ raids = off.raids, asyncRaids = true }, "Live", false)
	expect.falsy(ok, "raids off blocks")
end

tests["Config.LiveFlags has the contract keys"] = function()
	local lf = Config.LiveFlags
	expect.eq(lf.pollSeconds, 30, "pollSeconds")
	expect.eq(lf.firstLoadWaitSeconds, 5, "firstLoadWaitSeconds")
	expect.eq(lf.retryBaseSeconds, 5, "retryBaseSeconds")
	expect.eq(lf.retryMaxSeconds, 60, "retryMaxSeconds")
	expect.eq(lf.keyPrefix, "flag_", "keyPrefix")
end

tests["a failure before any success gives the committed values"] = function()
	local state = FlagRules.new(COMMITTED)
	state = FlagRules.apply(state, { ok = false }, 5)
	for name, value in COMMITTED do
		expect.eq(state.effective[name], value, name)
	end
	expect.eq(state.loadedAt, nil, "never loaded")
end

tests["the real Config.Flags: purchases, notifications and asyncRaids stay false whatever is live"] = function()
	local real: any = Config.Flags
	local live: { [string]: any } = {}
	for name in real do
		live[name] = true
	end
	local effective = FlagRules.resolve(real, live)
	expect.eq(effective.purchases, false, "purchases")
	expect.eq(effective.notifications, false, "notifications")
	expect.eq(effective.asyncRaids, false, "asyncRaids")
	-- Night events (F23) are committed false until the owner's week-two publish. Remove this line
	-- then: a live value can only lower the flag, so it is only checked while committed false.
	expect.eq(effective.events, false, "events")
end

tests["1,000 random live tables never raise a flag above its committed value"] = function()
	local rng = rngLib.new(20_221_130)
	local values: { any } = { true, false, 0, 1, "false", "true", {}, math.huge, -1 }
	local names = { "raids", "asyncRaids", "purchases", "trading", "notifications", "bogus", "" }
	for case = 1, 1000 do
		local live: { [string]: any } = {}
		for _, name in names do
			if rng.next() < 0.6 then
				live[name] = values[math.floor(rng.next() * #values) + 1]
			end
		end
		local effective = FlagRules.resolve(COMMITTED, live)
		for name, committed in COMMITTED do
			if not committed then
				expect.eq(effective[name], false, `case {case}: {name} raised`)
			elseif live[name] == false then
				expect.eq(effective[name], false, `case {case}: {name} not lowered`)
			else
				expect.eq(effective[name], true, `case {case}: {name} lowered by a non-false`)
			end
		end
		expect.eq(effective.bogus, nil, "no unknown key")
	end
end

return tests
