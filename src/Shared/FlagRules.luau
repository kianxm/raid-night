--!strict
--[[
	FlagRules: pure logic for live kill switches (F22). No Roblox services; `now` is an argument.

	Off-only rule: effective[name] = committed[name] and live[name] ~= false. A live value can
	switch a committed-on flag off and back on, but can never raise a flag above its committed
	value. Only an exact boolean `false` lowers a flag; anything else is ignored.
]]

local Config = require("./Config")

local FlagRules = {}

export type Flags = { [string]: boolean }
export type State = {
	committed: Flags,
	effective: Flags,
	loadedAt: number?,
	failures: number,
	nextRetryAt: number,
}
export type Result = { ok: boolean, live: { [string]: any }? }

local function copyFlags(flags: Flags): Flags
	return table.clone(flags)
end

-- The dashboard key for a flag name.
function FlagRules.keyFor(name: string): string
	return Config.LiveFlags.keyPrefix .. name
end

-- Merge live values over the committed flags. Returns (frozen effective, ignored names). `live` is
-- keyed by flag NAME (not dashboard key); unknown names and non-boolean values are ignored.
function FlagRules.resolve(committed: Flags, live: { [string]: any }?): (Flags, { string })
	local effective = copyFlags(committed)
	local ignored: { string } = {}
	if live then
		for name, value in live do
			if committed[name] == nil or type(value) ~= "boolean" then
				table.insert(ignored, tostring(name))
			elseif value == false then
				effective[name] = false
			end
		end
		table.sort(ignored)
	end
	return table.freeze(effective), ignored
end

function FlagRules.new(committed: Flags): State
	return {
		committed = committed,
		effective = table.freeze(copyFlags(committed)),
		loadedAt = nil,
		failures = 0,
		nextRetryAt = 0,
	}
end

-- Seconds to wait after the nth consecutive failure: base * 2^(n-1), capped.
function FlagRules.retryDelay(failures: number): number
	local n = math.max(1, failures)
	return math.min(Config.LiveFlags.retryBaseSeconds * 2 ^ (n - 1), Config.LiveFlags.retryMaxSeconds)
end

-- Apply a read result. Success replaces the effective flags; failure keeps the last known good ones.
-- Returns (new state, sorted names whose effective value moved).
function FlagRules.apply(state: State, result: Result, now: number): (State, { string })
	if result.ok then
		local effective = FlagRules.resolve(state.committed, result.live)
		local changed: { string } = {}
		for name, value in effective do
			if state.effective[name] ~= value then
				table.insert(changed, name)
			end
		end
		table.sort(changed)
		return {
			committed = state.committed,
			effective = effective,
			loadedAt = now,
			failures = 0,
			nextRetryAt = 0,
		},
			changed
	end
	local failures = state.failures + 1
	return {
		committed = state.committed,
		effective = state.effective,
		loadedAt = state.loadedAt,
		failures = failures,
		nextRetryAt = now + FlagRules.retryDelay(failures),
	}, {}
end

return FlagRules
