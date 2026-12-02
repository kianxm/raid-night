--!strict
--[[
	InventoryController (owner: ui agent): the Bag screen. Lists critters in Inventory with two
	big buttons each: send to the first free pad, or to the Vault. Display plus requests only;
	the server validates every PlaceCritter (pad locked, Vault full, critter busy).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Theme = Ui.theme
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local InventoryMath = require(Client:WaitForChild("Hud"):WaitForChild("InventoryMath"))
local HudMath = require(Client:WaitForChild("Hud"):WaitForChild("HudMath"))
local CritterCard = require(Client:WaitForChild("Ui"):WaitForChild("CritterCard"))
local Request = require(Client:WaitForChild("Request"))
local MenuController = require(script.Parent:WaitForChild("MenuController")) :: any
local DenController = require(script.Parent:WaitForChild("DenController")) :: any

local InventoryController = {}

local function tierOf(speciesId: string): string?
	local s = CritterCatalog.get(speciesId)
	return if s then s.tier else nil
end

-- "Common" or "Rare, Shiny".
function InventoryController.describe(critter: any): (string, string)
	local s = CritterCatalog.get(critter.speciesId)
	local tier = if s then s.tier else "?"
	local line = if critter.mutation ~= "None"
		then Strings.format(Strings.critterLineMutation, { tier = tier, mutation = critter.mutation })
		else Strings.format(Strings.critterLine, { tier = tier })
	return if s then s.name else "?", line
end

-- Card text for one critter (Collection.dc.html): name, tier tag, and "Shiny, 32/s" or "Not placed".
function InventoryController.cardInfo(critter: any, rebirths: number): CritterCard.Info
	local s = CritterCatalog.get(critter.speciesId)
	local rate = Economy.critterRate(critter, rebirths)
	local parts = {}
	if critter.mutation ~= "None" then
		table.insert(parts, critter.mutation)
	end
	table.insert(
		parts,
		if rate > 0
			then Strings.format(Strings.critterRate, { rate = HudMath.abbreviate(rate) })
			else Strings.critterNotPlaced
	)
	return {
		name = if s then s.name else "?",
		tier = if s then s.tier else nil,
		speciesId = critter.speciesId,
		mutation = critter.mutation,
		caption = table.concat(parts, ", "),
	}
end

function InventoryController.start()
	MenuController.register({
		id = "Bag",
		label = Strings.menuBag,
		color = Ui.COLOR.go,
		title = Strings.bagTitle,
		build = function(body)
			local status = Ui.label(body, Ui.BODY, Theme.type.body, Theme.color.inkDim)
			status.Name = "Status"
			status.LayoutOrder = 1
			local counts = Ui.label(body, Ui.DISPLAY, Theme.type.title - 4)
			counts.Name = "Counts"
			counts.LayoutOrder = 0
			counts.Size = UDim2.new(1, -8, 0, 28)
			counts.TextXAlignment = Enum.TextXAlignment.Left
			counts.ZIndex = 10
			status.Size = UDim2.new(1, -8, 0, 40)
			status.TextWrapped = true
			status.ZIndex = 10

			-- "Moved!" shows for a moment; the pushes that follow a move must not wipe it at once.
			local baseText = ""
			local flashUntil = 0
			local function flash(text: string)
				status.Text = text
				flashUntil = os.clock() + 2
				task.delay(2.1, function()
					if os.clock() >= flashUntil then
						status.Text = baseText
					end
				end)
			end

			local function move(uid: string, placement: string, padIndex: number?)
				Request.invoke(Net.Requests.PlaceCritter, function(_, ok)
					flash(if ok == true then Strings.placeDone else Strings.placeFailed)
				end, uid, placement, padIndex)
			end

			return function()
				local state = DenController.getState()
				for _, child in body:GetChildren() do
					if child:IsA("Frame") or child.Name == "BagHead" or child.Name == "DenHead" then
						child:Destroy()
					end
				end
				if not state then
					return
				end
				local usable = Economy.padCount(state.denLevel)
				local vaultUsed = InventoryMath.count(state.critters, "Vault")
				local vaultTotal = state.vaultSlots or 1
				local onSpots = InventoryMath.count(state.critters, "Pad")
				local free = InventoryMath.firstFreePad(state.critters, usable)
				local bag = InventoryMath.inPlacement(state.critters, "Inventory", tierOf)
				-- One story per screen: the counts say where every critter is, the line under them says
				-- what the bag is for (or why it is empty). Never "1 owned" above "nothing".
				counts.Text = Strings.format(Strings.bagCounts, {
					bag = tostring(#bag),
					used = tostring(vaultUsed),
					total = tostring(vaultTotal),
					pads = tostring(onSpots),
				})
				if #bag > 0 then
					baseText = Strings.bagHelp
				elseif #state.critters > 0 then
					baseText = Strings.bagEmptyOnSpots
				else
					baseText = Strings.bagEmptyNone
				end
				if os.clock() >= flashUntil then
					status.Text = baseText
				end
				local nextOrder = 1
				if #bag > 0 then
					local head = Ui.label(body, Ui.DISPLAY, Theme.type.label, Theme.color.gold)
					head.Name = "BagHead"
					head.LayoutOrder = nextOrder
					head.Size = UDim2.new(1, -8, 0, 22)
					head.TextXAlignment = Enum.TextXAlignment.Left
					head.Text = Strings.bagBagHead
					head.ZIndex = 10
					nextOrder += 1
				end
				for _, critter in bag do
					local i = nextOrder
					nextOrder += 1
					local row = Ui.card(body, "Row" .. i, i, 76)
					local info = InventoryController.cardInfo(critter, state.rebirths or 0)
					local tier = info.tier
					if tier then
						CritterCard.portrait(row, tier, 60, info.speciesId, info.mutation).Position =
							UDim2.fromOffset(8, 8)
					end
					local title = Ui.label(row, Ui.BODY, 16)
					title.Text = info.name
					title.Size = UDim2.new(0.5, -80, 0, 22)
					title.Position = UDim2.fromOffset(76, 8)
					title.TextXAlignment = Enum.TextXAlignment.Left
					title.ZIndex = 10
					if tier then
						local tag = CritterCard.tag(row, tier, CritterCard.TAG_WIDTH)
						tag.Position = UDim2.fromOffset(76, 34)
					end
					local sub = Ui.label(row, Ui.BODY, 12, Theme.color.inkMute)
					sub.Text = info.caption
					sub.Size = UDim2.new(0.5, -80, 0, 14)
					sub.Position = UDim2.fromOffset(76, 55)
					sub.TextXAlignment = Enum.TextXAlignment.Left
					sub.ZIndex = 10

					local toPad = Ui.button(row, "ToPad", Strings.bagToPad, Ui.COLOR.go, UDim2.new(0.25, -6, 0, 52))
					toPad.AnchorPoint = Vector2.new(1, 0.5)
					toPad.Position = UDim2.new(0.75, -4, 0.5, 0)
					toPad.ZIndex = 10
					Ui.setButton(
						toPad,
						if free ~= nil then Strings.bagToPad else Strings.bagSpotsFull,
						Ui.COLOR.go,
						free ~= nil
					)
					toPad.Activated:Connect(function()
						if free ~= nil then
							move(critter.uid, "Pad", free)
						end
					end)
					local toVault =
						Ui.button(row, "ToVault", Strings.bagToVault, Ui.COLOR.gold, UDim2.new(0.25, -6, 0, 52))
					toVault.AnchorPoint = Vector2.new(1, 0.5)
					toVault.Position = UDim2.new(1, -8, 0.5, 0)
					toVault.ZIndex = 10
					local vaultOpen = vaultUsed < vaultTotal
					Ui.setButton(
						toVault,
						if vaultOpen then Strings.bagToVault else Strings.bagVaultFull,
						Ui.COLOR.gold,
						vaultOpen
					)
					toVault.Activated:Connect(function()
						if vaultOpen then
							move(critter.uid, "Vault", nil)
						end
					end)
				end
				-- Critters already in the den (on a spot or in the Vault), so a child looking for the
				-- critter they just placed finds it here too (fixlist 46).
				local placed = {}
				for _, c in state.critters do
					if c.placement == "Pad" or c.placement == "Vault" then
						table.insert(placed, c)
					end
				end
				if #placed > 0 then
					local head = Ui.label(body, Ui.DISPLAY, Theme.type.label, Theme.color.gold)
					head.Name = "DenHead"
					head.LayoutOrder = nextOrder
					head.Size = UDim2.new(1, -8, 0, 22)
					head.TextXAlignment = Enum.TextXAlignment.Left
					head.Text = Strings.bagDenHead
					head.ZIndex = 10
					nextOrder += 1
				end
				for _, critter in placed do
					local row = Ui.card(body, "Placed" .. nextOrder, nextOrder, 76)
					nextOrder += 1
					local info = InventoryController.cardInfo(critter, state.rebirths or 0)
					local tier = info.tier
					if tier then
						CritterCard.portrait(row, tier, 60, info.speciesId, info.mutation).Position =
							UDim2.fromOffset(8, 8)
						local tag = CritterCard.tag(row, tier, CritterCard.TAG_WIDTH)
						tag.Position = UDim2.fromOffset(76, 34)
					end
					local title = Ui.label(row, Ui.BODY, 16)
					title.Text = info.name
					title.Size = UDim2.new(1, -90, 0, 22)
					title.Position = UDim2.fromOffset(76, 8)
					title.TextXAlignment = Enum.TextXAlignment.Left
					title.ZIndex = 10
					local sub = Ui.label(row, Ui.BODY, 12, Theme.color.inkMute)
					sub.Text = info.caption
						.. " - "
						.. (if critter.placement == "Vault" then Strings.bagDenVault else Strings.bagDenSpot)
					sub.Size = UDim2.new(1, -90, 0, 14)
					sub.Position = UDim2.fromOffset(76, 55)
					sub.TextXAlignment = Enum.TextXAlignment.Left
					sub.ZIndex = 10
				end
			end
		end,
	})
end

return InventoryController
