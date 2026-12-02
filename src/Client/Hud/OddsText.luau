--!strict
--[[
	OddsText (owner: ui agent): the odds of the NEXT bought egg as text, built from Economy's odds
	helpers only (D-028), so the HUD chip, the odds panel and the Shop egg card always agree.
	Display only; the server rolls. Needs ReplicatedStorage, so it has no Lune spec.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local HudMath = require(script.Parent:WaitForChild("HudMath"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local OddsText = {}

export type Tiers = { { tier: string, chance: number } }

-- Tier chances of the next egg with aligned percent labels. `rescue` = the free Common egg.
function OddsText.next(rescue: boolean): (Tiers, { string })
	local tiers = if rescue then Economy.rescueEggTierOdds() else Economy.eggTierOdds(Config.Economy.eggMaxTier)
	local chances = {}
	for _, t in tiers do
		table.insert(chances, t.chance)
	end
	return tiers, HudMath.percentLabels(chances)
end

-- One rich-text part per tier, "Name 12%". `colorOf` gives the tier colour (nil = plain text).
function OddsText.parts(tiers: Tiers, labels: { string }, short: boolean, colorOf: ((string) -> Color3?)?): { string }
	local parts = {}
	for i, t in tiers do
		local name = if short then (Strings.tierShort[t.tier] or string.sub(t.tier, 1, 3)) else t.tier
		local color = if colorOf then colorOf(t.tier) else nil
		if color then
			table.insert(parts, `<font color="#{color:ToHex()}">{name}</font> {labels[i]}`)
		else
			table.insert(parts, `{name} {labels[i]}`)
		end
	end
	return parts
end

return OddsText
