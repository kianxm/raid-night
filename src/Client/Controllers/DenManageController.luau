--!strict
--[[
	DenManageController (owner: ui agent): the Den screen. A grid of pads plus Vault and Bag
	chips. Tap a critter to select it, tap a pad to move it there (the server swaps if the pad
	is taken), or use To Vault. Display plus PlaceCritter requests only; the server
	validates every move, so a refused move just shows a short message.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local InventoryMath = require(Client:WaitForChild("Hud"):WaitForChild("InventoryMath"))
local CritterCard = require(Client:WaitForChild("Ui"):WaitForChild("CritterCard"))
local Request = require(Client:WaitForChild("Request"))
local MenuController = require(script.Parent:WaitForChild("MenuController")) :: any
local DenController = require(script.Parent:WaitForChild("DenController")) :: any
local InventoryController = require(script.Parent:WaitForChild("InventoryController")) :: any
local RebirthController = require(script.Parent:WaitForChild("RebirthController")) :: any
local Theme = Ui.theme

local DenManageController = {}

local function nameOf(speciesId: string): string
	local s = CritterCatalog.get(speciesId)
	return if s then s.name else "?"
end

local function tierOf(speciesId: string): string?
	local s = CritterCatalog.get(speciesId)
	return if s then s.tier else nil
end

function DenManageController.start()
	MenuController.register({
		id = "Den",
		label = Strings.menuDen,
		color = Ui.COLOR.glow,
		title = Strings.denTitle,
		build = function(body)
			-- PC (DeskCollection.dc.html): a wider popup, five cards across.
			local cap = body.Parent and body.Parent:FindFirstChildOfClass("UISizeConstraint")
			if cap and not Theme.touchEnabled() then
				cap.MaxSize = Vector2.new(720, 560)
			end
			local selected: string? = nil
			local updateRebirth = RebirthController.attach(body) -- F25: shows only when canRebirth

			local status = Ui.label(body, Ui.BODY, Theme.type.body, Theme.color.inkDim)
			status.Name = "Status"
			status.LayoutOrder = 0
			status.Size = UDim2.new(1, -8, 0, 24)
			status.TextXAlignment = Enum.TextXAlignment.Left
			status.Text = Strings.denPickHint
			status.ZIndex = 10

			local counts = Ui.label(body, Ui.DISPLAY, Theme.type.numberSm)
			counts.TextXAlignment = Enum.TextXAlignment.Left
			counts.Name = "Counts"
			counts.LayoutOrder = 4
			counts.Size = UDim2.new(1, -8, 0, 24)
			counts.ZIndex = 10

			-- What the three places mean, above the numbers that use those words (fixlist 31).
			for i, line in { Strings.denHelpSpot, Strings.denHelpVault, Strings.denHelpBag } do
				local help = Ui.label(body, Ui.BODY, Theme.type.caption, Theme.color.inkMute)
				help.Name = "Help" .. i
				help.LayoutOrder = i
				help.Size = UDim2.new(1, -8, 0, 20)
				help.TextXAlignment = Enum.TextXAlignment.Left
				help.Text = line
				help.ZIndex = 10
			end

			local grid = Instance.new("Frame")
			grid.Name = "Grid"
			grid.LayoutOrder = 5
			grid.BackgroundTransparency = 1
			grid.Size = UDim2.new(1, -8, 0, 0)
			grid.AutomaticSize = Enum.AutomaticSize.Y
			grid.ZIndex = 9
			local layout = Instance.new("UIGridLayout")
			layout.CellSize = UDim2.fromOffset(CritterCard.WIDTH, CritterCard.HEIGHT)
			layout.CellPadding = UDim2.fromOffset(6, 6)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = grid
			grid.Parent = body

			local chips = grid:Clone()
			chips.Name = "Chips"
			chips:ClearAllChildren()
			chips.LayoutOrder = 6
			local chipLayout = Instance.new("UIGridLayout")
			chipLayout.CellSize = UDim2.fromOffset(CritterCard.WIDTH, CritterCard.HEIGHT)
			chipLayout.CellPadding = UDim2.fromOffset(6, 6)
			chipLayout.SortOrder = Enum.SortOrder.LayoutOrder
			chipLayout.Parent = chips
			chips.Parent = body

			local actions = Instance.new("Frame")
			actions.Name = "Actions"
			actions.LayoutOrder = 7
			actions.BackgroundTransparency = 1
			actions.Size = UDim2.new(1, -8, 0, 52)
			actions.ZIndex = 9
			local actionLayout = Instance.new("UIListLayout")
			actionLayout.FillDirection = Enum.FillDirection.Horizontal
			actionLayout.Padding = UDim.new(0, 8)
			actionLayout.Parent = actions
			actions.Parent = body
			local toVault = Ui.button(actions, "ToVault", Strings.denToVault, Ui.COLOR.gold, UDim2.fromScale(1, 1))

			local refresh: () -> ()

			-- "Moved!" only once the server's own DenState shows the critter where we asked.
			-- `done` is what to say when it lands ("Moved!" or "Swapped!"). A push that lands after the
			-- 1.5 s wait still turns "Can't move it now" into the right word, so pending is kept.
			local pending: { uid: string, placement: string, padIndex: number?, stamp: number, done: string }? = nil

			local function landed(p: { uid: string, placement: string, padIndex: number? }): boolean
				local state = DenController.getState()
				if not state then
					return false
				end
				for _, c in state.critters do
					if c.uid == p.uid then
						return c.placement == p.placement and (p.placement ~= "Pad" or c.padIndex == p.padIndex)
					end
				end
				return false
			end

			local function move(placement: string, padIndex: number?)
				local uid = selected
				if uid == nil then
					return
				end
				-- A critter already standing on the target spot swaps places; say so.
				local swap = false
				local before = DenController.getState()
				if before and placement == "Pad" then
					for _, c in before.critters do
						if c.placement == "Pad" and c.padIndex == padIndex and c.uid ~= uid then
							swap = true
						end
					end
				end
				Request.invoke(Net.Requests.PlaceCritter, function(_, ok)
					if ok == true then
						selected = nil
						local done = if swap then Strings.placeSwapped else Strings.placeDone
						local p = {
							uid = uid,
							placement = placement,
							padIndex = padIndex,
							stamp = os.clock(),
							done = done,
						}
						if landed(p) then
							status.Text = done
						else
							-- The push may land just after the reply; wait briefly for it, and if it
							-- still has not, say so but keep listening for it.
							pending = p
							task.delay(1.5, function()
								if pending == p then
									status.Text = Strings.placeFailed
								end
							end)
						end
					else
						status.Text = Strings.placeFailed
					end
					refresh()
				end, uid, placement, padIndex)
			end

			toVault.Activated:Connect(function()
				move("Vault", nil)
			end)

			local function pick(uid: string, name: string)
				pending = nil
				selected = if selected == uid then nil else uid
				status.Text = if selected
					then Strings.format(Strings.denSelected, { name = name })
					else Strings.denPickHint
				refresh()
			end

			refresh = function()
				local state = DenController.getState()
				if not state then
					return
				end
				local rebirths = state.rebirths or 0
				updateRebirth(state)
				local p = pending
				if p and landed(p) then
					pending = nil
					status.Text = p.done
				end
				for _, parent in { grid, chips } do
					for _, child in parent:GetChildren() do
						if child:IsA("GuiButton") then
							child:Destroy()
						end
					end
				end
				local usable = Economy.padCount(state.denLevel)
				local slots = InventoryMath.padSlots(state.critters, usable)
				local used = 0
				for _, slot in slots do
					local c = slot.critter
					if c then
						used += 1
					end
					local info = if c
						then InventoryController.cardInfo(c, rebirths)
						else { name = Strings.denPadEmpty, tier = nil, caption = "" }
					local b = CritterCard.button(grid, slot.index, info, c ~= nil and c.uid == selected)
					b.Activated:Connect(function()
						if c and (selected == nil or selected == c.uid) then
							pick(c.uid, nameOf(c.speciesId))
						elseif selected ~= nil then
							move("Pad", slot.index)
						end
					end)
				end
				local vault = InventoryMath.inPlacement(state.critters, "Vault", tierOf)
				for i, c in vault do
					local b = CritterCard.button(chips, i, InventoryController.cardInfo(c, rebirths), c.uid == selected)
					b.Activated:Connect(function()
						pick(c.uid, nameOf(c.speciesId))
					end)
				end
				local bagCount = InventoryMath.count(state.critters, "Inventory")
				counts.Text = table.concat({
					Strings.format(Strings.denPads, { used = tostring(used), total = tostring(usable) }),
					Strings.format(
						Strings.denVault,
						{ used = tostring(#vault), total = tostring(state.vaultSlots or 1) }
					),
					Strings.format(Strings.denBag, { n = tostring(bagCount) }),
				}, "   ")
				-- A greyed button always says why.
				local sel: any = nil
				for _, c in state.critters do
					if c.uid == selected then
						sel = c
					end
				end
				local vaultTotal = state.vaultSlots or 1
				local reason: string? = nil
				if sel == nil then
					reason = Strings.denPickFirst
				elseif sel.placement == "Vault" then
					reason = Strings.denInVault
				elseif #vault >= vaultTotal then
					reason = Strings.denVaultFull
				end
				Ui.setButton(toVault, reason or Strings.denToVault, Ui.COLOR.gold, reason == nil)
			end
			return refresh
		end,
	})
end

return DenManageController
