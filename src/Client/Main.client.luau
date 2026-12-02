--!strict
--[[
	Client entry point (owner: ui agent). Starts controllers. The client renders and requests;
	it never decides game outcomes. Remote names and payloads: Shared/Net.luau.
]]

local Controllers = script.Parent:WaitForChild("Controllers")

require(script.Parent:WaitForChild("Ui"):WaitForChild("PadNav")).start() -- ButtonB closes panels

for _, name in
	{
		"RevengeController", -- first: it must hear RevengeJoinStatus the moment a teleport lands
		"DenController",
		"HudController",
		"MenuController", -- before the screens that register with it
		"ShopController",
		"InventoryController",
		"RebirthController", -- before DenManageController: the Den panel attaches its button
		"DenManageController",
		"SettingsController",
		"GearController",
		"CritterIdleController",
		"CritterLabelController",
		"SoundController",
		"RaidLogController",
		"DenStatusController",
		"RaidPortalController",
		"RaidHudController",
		"OnboardingController",
		"OptInController",
		"EventController", -- last: its pill sits against the left group, its panel registers with the menu
	}
do
	local controller = require(Controllers:WaitForChild(name)) :: any
	controller.start()
end
