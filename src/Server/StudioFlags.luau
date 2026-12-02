--!strict
--[[
	StudioFlags: the one server-side place that decides whether raids and async raids are on.

	Every flag now comes from FlagService (committed Config.Flags, lowered live; F22). Config.Flags
	is deep-frozen, so a playtest cannot raise it. Studio playtests instead set the ServerStorage
	attribute StudioAsyncRaids = true to count asyncRaids as on. The attribute is read only when
	RunService:IsStudio(), so it can never switch anything on in a live server. To force a flag
	OFF on a running Studio server, FlagService reads the attribute StudioFlagOff_<name>.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FlagService = require(script.Parent.Services.FlagService)
local Escrow = require(ReplicatedStorage.Shared.Escrow)

local STUDIO_ASYNC = "StudioAsyncRaids"
local STUDIO_EVENTS = "StudioEvents"

local StudioFlags = {}

-- True when asyncRaids counts as on: the committed flag, or the Studio-only playtest switch.
function StudioFlags.asyncRaidsOn(): boolean
	if FlagService.get("asyncRaids") then
		return true
	end
	-- The Studio switch never revives a flag that was forced off in Studio.
	return RunService:IsStudio()
		and ServerStorage:GetAttribute(STUDIO_ASYNC) == true
		and ServerStorage:GetAttribute("StudioFlagOff_asyncRaids") ~= true
end

-- True when night events (F23) count as on: the live flag, or the Studio-only playtest switch
-- ServerStorage.StudioEvents. A StudioFlagOff_events always wins over the force-on.
function StudioFlags.eventsOn(): boolean
	if FlagService.get("events") then
		return true
	end
	return RunService:IsStudio()
		and ServerStorage:GetAttribute(STUDIO_EVENTS) == true
		and ServerStorage:GetAttribute("StudioFlagOff_events") ~= true
end

-- Any flag, live (FlagService). Unknown names are off.
function StudioFlags.get(name: string): boolean
	return FlagService.get(name)
end

-- The live flags with the Studio override applied, ready for Escrow.canStartTransfer.
function StudioFlags.killSwitches(): Escrow.KillSwitches
	return { raids = FlagService.get("raids"), asyncRaids = StudioFlags.asyncRaidsOn() }
end

return StudioFlags
