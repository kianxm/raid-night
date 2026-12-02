--!strict
--[[
	FlagService (F22): the only reader of Config.Flags and of ConfigService.

	effective[name] = Config.Flags[name] and live[name] ~= false (FlagRules). A live value can only
	switch a flag OFF; it never raises one above its committed value. Before the first good read,
	the committed values apply. After a failed read, the last good values stay.

	Live source: Experience Configs keys `flag_<name>` (boolean), edited in the Creator Dashboard.
	ConfigService: GetConfigAsync() yields and returns a ConfigSnapshot; snapshot.Error ~= None means
	the load failed; GetValue(key), UpdateAvailable event, Refresh(). Every call is under pcall.
	Studio never calls ConfigService unless ServerStorage.StudioUseLiveConfig is true (attribute or
	BoolValue).

	Studio-only flip for playtests (ignored in a live server): set the ServerStorage attribute
	`StudioFlagOff_<name>` = true to force that flag off on the running server, nil/false to release.

	Switches block NEW actions. Escrow recovery and in-flight transfers never read a flag.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local FlagRules = require(Shared:WaitForChild("FlagRules"))

local FlagService = {}

type Listener = (name: string, on: boolean, wasOn: boolean) -> ()

local STUDIO_OFF_PREFIX = "StudioFlagOff_"

local committed: FlagRules.Flags = Config.Flags :: any
local state: FlagRules.State = FlagRules.new(committed)
local configLive: { [string]: any }? = nil -- last good dashboard values, by flag name
local listeners: { Listener } = {}
local warnedIgnored: { [string]: boolean } = {}
local snapshot: any = nil
local fetching = false
local fetchStartedAt = 0
local fetchSerial = 0 -- which fetch owns `fetching`: a hung one that returns late must not clear a newer one's flag
local warnedUnknown: { [string]: boolean } = {}
local started = false

local function now(): number
	return os.clock()
end

local function studioLive(): { [string]: any }
	local out: { [string]: any } = {}
	if RunService:IsStudio() then
		for name in committed do
			if ServerStorage:GetAttribute(STUDIO_OFF_PREFIX .. name) == true then
				out[name] = false
			end
		end
	end
	return out
end

-- Dashboard values, with the Studio override laid on top (false wins).
local function merged(): { [string]: any }
	local out: { [string]: any } = {}
	if configLive then
		for name, value in configLive do
			out[name] = value
		end
	end
	for name, value in studioLive() do
		out[name] = value
	end
	return out
end

local function notify(changed: { string }, previous: FlagRules.Flags, source: string)
	for _, name in changed do
		local on = state.effective[name]
		local wasOn = previous[name]
		print(`[FlagService] {name} {if wasOn then "on" else "off"} -> {if on then "on" else "off"} ({source})`)
		for _, fn in listeners do
			local ok, err = pcall(fn, name, on, wasOn)
			if not ok then
				warn(`[FlagService] listener failed for {name}: {err}`)
			end
		end
	end
end

local function commit(result: FlagRules.Result, source: string, keepRetry: boolean?)
	local previous = state.effective
	local newState, changed = FlagRules.apply(state, result, now())
	if keepRetry then
		-- A Studio override is not a read of the source: leave the retry backoff alone.
		newState.failures = state.failures
		newState.nextRetryAt = state.nextRetryAt
		newState.loadedAt = state.loadedAt
	end
	state = newState
	notify(changed, previous, source)
end

local function warnIgnored(live: { [string]: any })
	local _, ignored = FlagRules.resolve(committed, live)
	for _, name in ignored do
		local key = `{name}={tostring(live[name])}`
		if not warnedIgnored[key] then
			warnedIgnored[key] = true
			warn(`[FlagService] ignoring live value {key} (unknown flag or not a boolean)`)
		end
	end
end

-- Read every flag_* key from the held snapshot. Returns nil when the read fails.
local function readSnapshot(): { [string]: any }?
	if snapshot == nil then
		return nil
	end
	local live: { [string]: any } = {}
	for name in committed do
		local ok, value = pcall(function()
			return snapshot:GetValue(FlagRules.keyFor(name))
		end)
		if not ok then
			return nil
		end
		if value ~= nil then
			live[name] = value
		end
	end
	return live
end

local function reread(source: string)
	local live = readSnapshot()
	if live == nil then
		commit({ ok = false }, source)
		return
	end
	warnIgnored(live)
	-- Only booleans can matter; keep every value so the rules decide what to ignore.
	configLive = live
	commit({ ok = true, live = merged() }, source)
end

-- One read of ConfigService. May throw (the caller pcalls it). A late result is dropped when a
-- snapshot already arrived.
local function doFetch()
	local snap = game:GetService("ConfigService"):GetConfigAsync()
	if snapshot ~= nil then
		return
	end
	if snap == nil or snap.Error ~= Enum.ConfigSnapshotErrorState.None then
		commit({ ok = false }, "live")
		return
	end
	snapshot = snap
	snap.UpdateAvailable:Connect(function()
		local refreshed = pcall(function()
			snap:Refresh()
		end)
		if refreshed then
			reread("live")
		else
			commit({ ok = false }, "live")
		end
	end)
	reread("live")
end

local function fetch()
	if fetching then
		return
	end
	fetching = true
	fetchStartedAt = now()
	fetchSerial += 1
	local mine = fetchSerial
	local ok, err = pcall(doFetch)
	if fetchSerial == mine then
		fetching = false
	end
	if not ok then
		warn(`[FlagService] config read failed: {err}`)
		commit({ ok = false }, "live")
	end
end

-- One poll tick. Never throws out to the loop (the caller pcalls it too).
local function pollTick()
	if snapshot == nil then
		if fetching then
			-- Watchdog: a GetConfigAsync that never returns must not block retries forever.
			if now() - fetchStartedAt > Config.LiveFlags.retryMaxSeconds then
				fetching = false
				fetchSerial += 1 -- the hung fetch no longer owns the flag
				commit({ ok = false }, "live")
			end
		elseif now() >= state.nextRetryAt then
			task.spawn(fetch)
		end
		return
	end
	local refreshed = pcall(function()
		snapshot:Refresh()
	end)
	if refreshed then
		reread("live")
	else
		commit({ ok = false }, "live")
	end
end

local function liveConfigAllowed(): boolean
	if not RunService:IsStudio() then
		return true
	end
	if ServerStorage:GetAttribute("StudioUseLiveConfig") == true then
		return true
	end
	local value = ServerStorage:FindFirstChild("StudioUseLiveConfig")
	return value ~= nil and value:IsA("BoolValue") and value.Value == true
end

-- True when the flag is on. Unknown names fail closed.
function FlagService.get(name: string): boolean
	local value = state.effective[name]
	if value == nil then
		if not warnedUnknown[tostring(name)] then
			warnedUnknown[tostring(name)] = true
			warn(`[FlagService] unknown flag {tostring(name)}`)
		end
		return false
	end
	return value
end

-- Studio only: true while ServerStorage attribute StudioFlagOff_<name> is set. Always false live.
function FlagService.studioForcedOff(name: string): boolean
	return RunService:IsStudio() and ServerStorage:GetAttribute(STUDIO_OFF_PREFIX .. name) == true
end

-- The frozen effective table, ready for Escrow.canStartTransfer.
function FlagService.killSwitches(): any
	return state.effective
end

-- Called synchronously after a swap. Listeners must not yield.
function FlagService.onChanged(fn: Listener)
	table.insert(listeners, fn)
end

function FlagService.start()
	if started then
		return
	end
	started = true
	if RunService:IsStudio() then
		-- Studio playtest flip: StudioFlagOff_<name> attributes on ServerStorage.
		ServerStorage.AttributeChanged:Connect(function(attr: string)
			if string.sub(attr, 1, #STUDIO_OFF_PREFIX) == STUDIO_OFF_PREFIX then
				commit({ ok = true, live = merged() }, "studio override", true)
			end
		end)
		commit({ ok = true, live = merged() }, "studio override", true) -- an attribute set before start
	end
	if not liveConfigAllowed() then
		return
	end
	local firstDone = false
	task.spawn(function()
		fetch()
		firstDone = true
	end)
	local deadline = now() + Config.LiveFlags.firstLoadWaitSeconds
	while not firstDone and now() < deadline do
		task.wait(0.1)
	end
	task.spawn(function()
		local lastRefreshAt = now()
		while true do
			task.wait(1)
			-- With a snapshot, Refresh every pollSeconds; without one, retry when nextRetryAt is due.
			if snapshot == nil or now() - lastRefreshAt >= Config.LiveFlags.pollSeconds then
				lastRefreshAt = now()
				local ok, err = pcall(pollTick)
				if not ok then
					warn(`[FlagService] poll tick failed: {err}`)
				end
			end
		end
	end)
end

return FlagService
