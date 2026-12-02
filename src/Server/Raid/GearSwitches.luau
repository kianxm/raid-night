--!strict
--[[
	GearSwitches: the gear kill switches as the server reads them (D-068). Config.Gear is frozen, so
	a Studio playtest cannot flip a switch there; GearTestHook (Raid/Gear.luau) sets an override here
	instead. Server memory only, honoured only when RunService:IsStudio(), never an attribute, never
	written to Config, a profile or Config.Flags. In a live server the overrides are ignored.

	Gear.luau (UseGear) and IncomeService (UpgradeGear) both read `GearSwitches.effective()` and pass
	it to the pure GearRules.switchedOn / canUse, so a switched-off item refuses both.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Profile = require(ReplicatedStorage.Shared.Profile) :: any

local GearSwitches = {}

local overrideAll: boolean? = nil
local overrideItems: { [string]: boolean } = {}

-- Set a switch override. `target` is a gear id or "all"; `value` nil = back to the Config default.
-- Returns false for an unknown target.
function GearSwitches.set(target: any, value: boolean?): boolean
	if target == "all" then
		overrideAll = value
		return true
	end
	if not Profile.isGearId(target) then
		return false
	end
	overrideItems[target] = value :: any
	return true
end

function GearSwitches.clear()
	overrideAll = nil
	table.clear(overrideItems)
end

-- Is anything overridden right now (Studio only)?
function GearSwitches.active(): boolean
	return RunService:IsStudio() and (overrideAll ~= nil or next(overrideItems) ~= nil)
end

-- A Config.Gear-shaped table (`enabled`, `items.<id>.enabled`) with the overrides applied; Config.Gear
-- itself when there are none.
function GearSwitches.effective(): any
	if not GearSwitches.active() then
		return Config.Gear
	end
	local items = {}
	for id, item in Config.Gear.items do
		local on = overrideItems[id]
		items[id] = { enabled = if on ~= nil then on else item.enabled }
	end
	local all = if overrideAll ~= nil then overrideAll else Config.Gear.enabled
	return { enabled = all, items = items }
end

-- "grapple=on smoke=default ... all=off", for the hook's status line.
function GearSwitches.describe(): string
	local parts = {}
	for _, id in Profile.GEAR_IDS do
		local on = overrideItems[id]
		local base = Config.Gear.items[id].enabled ~= false
		table.insert(
			parts,
			`{id}={if on == nil then (if base then "on" else "off") .. " (default)" else (if on then "on" else "off")}`
		)
	end
	local all = if overrideAll == nil
		then (if Config.Gear.enabled ~= false then "on" else "off") .. " (default)"
		else (if overrideAll then "on" else "off")
	table.insert(parts, `all={all}`)
	return table.concat(parts, ", ")
end

return GearSwitches
