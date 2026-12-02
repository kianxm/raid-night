--!strict
--[[
	ReportMath (owner: ui agent): which version of the Report card to show and which copy it uses.
	Pure: no Roblox services, so Lune tests it. The card itself is Controllers/ReportCard.luau.
]]

local ReportMath = {}

export type Variant = "InServer" | "Offline" | "Unknown"
export type Mode = "touch" | "desktop" | "gamepad"

-- The name could not be loaded: Unknown wins. Otherwise the player is either here or not.
function ReportMath.variant(inServer: boolean, nameKnown: boolean): Variant
	if not nameKnown then
		return "Unknown"
	end
	return if inServer then "InServer" else "Offline"
end

-- The Strings key of the "where is Roblox's Report" step for this input mode.
function ReportMath.stepKey(mode: Mode): string
	if mode == "gamepad" then
		return "reportStepPad"
	elseif mode == "touch" then
		return "reportStepTouch"
	end
	return "reportStepKeys"
end

-- "Blocking also ends your revenge on them": only where Block is offered and a revenge is live.
function ReportMath.showRevengeLine(variant: Variant, canRevenge: boolean): boolean
	return variant == "InServer" and canRevenge
end

return ReportMath
