--!strict
--[[
	ShopController (owner: ui agent): the Shop screen. Buy an egg or upgrade the den with Glow.
	Every button shows its price; there is no Robux item and no paid randomness at launch. The
	odds are one tap away in the HUD chip. The client only requests; the server answers.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local GearRules = require(Shared:WaitForChild("GearRules")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Theme = Ui.theme
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local HudMath = require(Client:WaitForChild("Hud"):WaitForChild("HudMath"))
local ShopMath = require(Client:WaitForChild("Hud"):WaitForChild("ShopMath"))
local LanternBanner = require(Client:WaitForChild("Hud"):WaitForChild("LanternBanner"))
local Request = require(Client:WaitForChild("Request"))
local MenuController = require(script.Parent:WaitForChild("MenuController")) :: any
local GearController = require(script.Parent:WaitForChild("GearController")) :: any
local OnboardingController = require(script.Parent:WaitForChild("OnboardingController")) :: any
local DenController = require(script.Parent:WaitForChild("DenController")) :: any
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav")) :: any
local HatchBus = require(Client:WaitForChild("Hud"):WaitForChild("HatchBus"))
local OddsText = require(Client:WaitForChild("Hud"):WaitForChild("OddsText"))

local ShopController = {}

local function offerText(offer: ShopMath.Offer, buyText: string, freeText: string): string
	if offer.label == "free" then
		return freeText
	elseif offer.label == "max" then
		return Strings.shopMaxLevel
	end
	return Strings.format(buyText, { price = HudMath.abbreviate(offer.price) })
end

local CARD_HEIGHT = 168

local function card(body: Instance, name: string, order: number, color: Color3)
	local c = Ui.card(body, name, order, CARD_HEIGHT)
	local title = Ui.label(c, Ui.DISPLAY, 24)
	title.Name = "Title"
	title.Size = UDim2.new(1, -16, 0, 30)
	title.Position = UDim2.fromOffset(8, 6)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 10
	local note = Ui.label(c, Ui.BODY, 16, Ui.COLOR.dim)
	note.Name = "Note"
	note.Size = UDim2.new(1, -16, 0, 20)
	note.Position = UDim2.fromOffset(8, 38)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.ZIndex = 10
	-- Odds line (egg card only fills it) and the starter-deal tag, both 14 px or more.
	local odds = Theme.bodyText(c, 14, Ui.COLOR.dim)
	odds.Name = "Odds"
	odds.TextScaled = false
	odds.TextSize = 14
	odds.RichText = true
	odds.TextWrapped = true
	odds.TextXAlignment = Enum.TextXAlignment.Left
	odds.TextYAlignment = Enum.TextYAlignment.Top
	odds.Size = UDim2.new(1, -16, 0, 36)
	odds.Position = UDim2.fromOffset(8, 60)
	odds.ZIndex = 10
	local tag = Theme.bodyText(c, 14, Ui.COLOR.gold)
	tag.Name = "StarterDeal"
	tag.TextScaled = false
	tag.TextSize = 14
	tag.TextXAlignment = Enum.TextXAlignment.Right
	tag.Size = UDim2.new(0.55, -8, 0, 20)
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -8, 0, 12)
	tag.Text = Strings.starterDeal
	tag.Visible = false
	tag.ZIndex = 10
	local button = Ui.button(c, "Action", "", color, UDim2.new(1, -16, 0, 52))
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -8)
	button.ZIndex = 10
	return title, note, button, odds, tag
end

local REFETCH_SECONDS = 15 -- GetShopOffers and GetGear are rate limited; refresh() runs often

local function header(body: Instance, text: string, order: number): TextLabel
	local h = Ui.label(body, Ui.DISPLAY, 22, Ui.COLOR.dim)
	h.Name = "Header"
	h.LayoutOrder = order
	h.Size = UDim2.new(1, -8, 0, 30)
	h.Text = text
	h.TextXAlignment = Enum.TextXAlignment.Left
	h.ZIndex = 9
	return h
end

-- A compact row: title and note on the left, one big button on the right.
local function row(body: Instance, name: string, order: number, withDesc: boolean?)
	local c = Ui.card(body, name, order, if withDesc then 136 else 84)
	local title = Ui.label(c, Ui.DISPLAY, 22)
	title.Size = UDim2.new(0.5, -12, 0, 30)
	title.Position = UDim2.fromOffset(8, 10)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 10
	local note = Ui.label(c, Ui.BODY, 15, Ui.COLOR.dim)
	note.Size = UDim2.new(0.5, -12, 0, 24)
	note.Position = UDim2.fromOffset(8, 46)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.ZIndex = 10
	local button = Ui.button(c, "Action", "", Ui.COLOR.gold, UDim2.new(0.5, -8, 0, 56))
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -8, 0.5, 0)
	button.ZIndex = 10
	if withDesc then
		-- Gear: name and one plain line on top, then the note (left) and the button (right).
		title.Size = UDim2.new(1, -16, 0, 28)
		title.Position = UDim2.fromOffset(8, 6)
		local desc = Theme.bodyText(c, 14, Ui.COLOR.dim)
		desc.Name = "Desc"
		desc.TextScaled = false
		desc.TextSize = 14
		desc.TextWrapped = true
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.Size = UDim2.new(1, -16, 0, 36)
		desc.Position = UDim2.fromOffset(8, 36)
		desc.ZIndex = 10
		note.Size = UDim2.new(0.5, -12, 0, 48)
		note.Position = UDim2.fromOffset(8, 78)
		note.TextWrapped = true
		button.AnchorPoint = Vector2.new(1, 1)
		button.Position = UDim2.new(1, -8, 1, -8)
	end
	return c, title, note, button
end

-- The Robux section (server's GetShopOffers) and the Glow gear section (GetGear). Returns a
-- `refresh(state)`. Robux rows are only prompted here; the server grants at the receipt.
local function buildExtras(body: Instance)
	local player = Players.LocalPlayer
	-- Robux sits after the gear (orders 200+); the gear is what a new player can buy with Glow.
	local robuxHeader = header(body, Strings.shopRobuxHeader, 200)
	local robuxNote = Ui.label(body, Ui.BODY, 16, Ui.COLOR.dim)
	robuxNote.Name = "RobuxNote"
	robuxNote.LayoutOrder = 201
	robuxNote.Size = UDim2.new(1, -8, 0, 28)
	robuxNote.Text = Strings.shopLoading
	robuxNote.ZIndex = 9
	header(body, Strings.shopGearHeader, 99)

	local offers: any = nil -- last GetShopOffers answer
	local gear: any = nil -- last GetGear answer
	local offerRows: { [string]: any } = {}
	local gearRows: { [string]: any } = {}
	local gearHold: { [string]: { text: string, untilClock: number } } = {}
	local gearPending: { [string]: boolean } = {} -- tapped, server not answered (and state not refreshed) yet
	local lastFetch = 0
	local lastGlow = 0
	local lastRate = 0
	local render: () -> ()

	local function fetch()
		lastFetch = os.clock()
		Request.invoke(Net.Requests.GetShopOffers, function(ok, result)
			offers = if ok and type(result) == "table" then result else nil
			render()
		end)
		Request.invoke(Net.Requests.GetGear, function(ok, result)
			gear = if ok and type(result) == "table" then result else nil
			render()
		end)
	end

	local function prompt(offer: any)
		if not ShopMath.robux(offer.id, offer.price).available then
			return
		end
		if offer.kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, offer.id)
		else
			MarketplaceService:PromptProductPurchase(player, offer.id)
		end
	end

	local function rowFor(rows: any, key: string, order: number, onTap: () -> (), withDesc: boolean?)
		local r = rows[key]
		if not r then
			local frame, title, note, button = row(body, key, order, withDesc)
			r = { frame = frame, title = title, note = note, button = button, desc = frame:FindFirstChild("Desc") }
			rows[key] = r
			button.Activated:Connect(function()
				r.onTap()
			end)
		end
		r.onTap = onTap
		return r
	end

	render = function()
		-- Robux rows: show only what the server returned.
		local list: { any } = if offers
				and offers.policyKnown == true
				and type(offers.offers) == "table"
			then offers.offers
			else {}
		local loaded = offers ~= nil and offers.policyKnown == true
		-- An empty Robux shelf shows nothing at all once loaded; "Loading..." only while unknown.
		robuxNote.Visible = not loaded
		robuxHeader.Visible = #list > 0
		robuxNote.Text = if offers == nil or offers.policyKnown ~= true
			then Strings.shopLoading
			else Strings.shopRobuxNone
		local seen: { [string]: boolean } = {}
		for i, offer in list do
			local key = tostring(offer.key)
			seen[key] = true
			local r = rowFor(offerRows, key, 201 + i, function()
				prompt(offer)
			end)
			local info = ShopMath.robux(offer.id, offer.price)
			r.frame.Visible = true
			r.title.Text = Strings.offerNames[key] or Strings.offerGeneric
			r.note.Text = if info.available then "" else Strings.shopNotAvailable
			Ui.setButton(
				r.button,
				if info.available
					then Strings.format(Strings.shopRobuxFor, { price = tostring(info.price) })
					else Strings.shopNotAvailable,
				Ui.COLOR.go,
				info.available
			)
		end
		for key, r in offerRows do
			r.frame.Visible = seen[key] == true
		end

		-- Gear rows.
		if type(gear) == "table" then
			for i, slot in gear do
				local r = rowFor(gearRows, slot.id, 100 + i, function()
					if gearPending[slot.id] then
						return
					end
					gearPending[slot.id] = true
					render() -- shows "..." and disables the button at once
					Request.invoke(Net.Requests.UpgradeGear, function(_, ok, reason)
						-- false = refused, nothing spent: say why right on the row
						local text = if ok == true
							then Strings.shopGearDone
							elseif type(reason) == "string" and reason ~= "" then reason
							else Strings.shopGearFailed
						gearRows[slot.id].note.Text = text
						if ok ~= true then
							gearHold[slot.id] = { text = text, untilClock = os.clock() + 3 }
							task.delay(3.1, render) -- let the normal note come back
						end
						lastFetch = 0
						task.delay(0.3, fetch)
						task.delay(0.9, function() -- the fresh level and price have landed by now
							gearPending[slot.id] = nil
							render()
						end)
						task.delay(0.5, GearController.refresh) -- the HUD bar's levels and cooldowns
					end, slot.id)
				end, true)
				local on = GearRules.switchedOn(Config.Gear, slot.id)
				local cost = if on then GearRules.upgradeCost(slot.id, slot.level) else nil
				local g = ShopMath.gear(slot.level, lastGlow, cost, on and cost == nil and slot.level > 0)
				r.frame.Visible = on -- a gear switched off in Config (the lockpick) is not shown at all
				r.title.Text = Strings.gearNames[slot.id] or slot.id
				if r.desc then
					r.desc.Text = Strings.gearDescs[slot.id] or ""
				end
				local hold = gearHold[slot.id]
				if hold and os.clock() < hold.untilClock then
					r.note.Text = hold.text -- a refusal reason stays readable across re-renders
				elseif g.label == "need" then
					local w = ShopMath.wait(g.missing, lastRate)
					r.note.Text = if w
						then Strings.format(Strings.shopGearWait, {
							n = HudMath.abbreviate(g.missing),
							t = Strings.format(
								(Strings :: any)["shopWait" .. (if w.unit == "sec"
									then "Sec"
									elseif w.unit == "min" then "Min"
									else "Hour")],
								{ n = tostring(w.n) }
							),
						})
						else Strings.format(Strings.shopNeedGlow, { n = HudMath.abbreviate(g.missing) })
				elseif slot.level <= 0 then
					r.note.Text = Strings.shopGearNotOwned
				else
					r.note.Text = Strings.format(Strings.shopGearLevel, { n = tostring(slot.level) })
				end
				local text = if g.label == "max"
					then Strings.shopMaxLevel
					elseif g.label == "off" then Strings.shopGearOff
					else Strings.format(
						if slot.level <= 0 then Strings.shopGearBuyFor else Strings.shopGearUpgradeFor,
						{ price = HudMath.abbreviate(g.cost) }
					)
				if gearPending[slot.id] then
					Ui.setButton(r.button, Strings.shopPending, Ui.COLOR.glow, false)
				else
					Ui.setButton(r.button, text, Ui.COLOR.glow, g.enabled)
				end
			end
		end
	end

	local function afterPurchase()
		task.delay(2, fetch) -- the server grants at the receipt, a moment after the prompt closes
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(afterPurchase)
	MarketplaceService.PromptProductPurchaseFinished:Connect(afterPurchase)

	return function(state: any)
		lastGlow = state.glow
		lastRate = if type(state.ratePerSecond) == "number" then state.ratePerSecond else 0
		if os.clock() - lastFetch > REFETCH_SECONDS then
			fetch()
		else
			render()
		end
	end
end

-- The world Shop stall (F18): each den streams in a `ShopStall` part holding a `ShopPrompt`. A trigger
-- opens the same Shop panel the left-stack button opens (MenuController.show closes any other panel).
-- No remote: the panel's own buys ask the server. Not while raiding (the stall is in the home map).
local wiredPrompts: { [Instance]: boolean } = {}
local PROMPT_W, PROMPT_H = 150, 56 -- px: a chunky tap target (over the 44 px minimum)

local function wireStallPrompt(prompt: Instance)
	if wiredPrompts[prompt] or not prompt:IsA("ProximityPrompt") or prompt.Name ~= "ShopPrompt" then
		return
	end
	local stall = prompt.Parent
	if stall and stall:IsA("Attachment") then
		stall = stall.Parent -- the prompt sits on an Attachment at the counter front
	end
	if
		not stall
		or not stall:IsA("BasePart")
		or stall.Name ~= "ShopStall"
		or stall:GetAttribute("ShopStall") ~= true
	then
		return
	end
	wiredPrompts[prompt] = true
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton -- local only: never hides a den prompt
	prompt.Style = Enum.ProximityPromptStyle.Custom -- the default UI is AlwaysOnTop; we draw our own
	local function openShop()
		if Players.LocalPlayer:GetAttribute("RaidHudActive") == true then
			return
		end
		MenuController.show("Shop")
	end
	local adornee: Instance = if prompt.Parent and prompt.Parent:IsA("Attachment") then prompt.Parent else stall
	local gui: BillboardGui? = nil
	local function hideButton()
		if gui then
			gui:Destroy()
			gui = nil
		end
	end
	prompt.PromptShown:Connect(function()
		hideButton()
		local g = Instance.new("BillboardGui")
		g.Name = "ShopPromptButton"
		g.Adornee = adornee
		g.Size = UDim2.fromOffset(PROMPT_W, PROMPT_H)
		g.AlwaysOnTop = false
		g.LightInfluence = 0
		g.ResetOnSpawn = false
		g.Active = true
		-- Measured from the CAMERA (third person sits ~12 studs behind the player), not the character:
		-- the prompt's own distance already decides when this exists, so keep the cap loose.
		g.MaxDistance = 60
		local b = Theme.button(g, "Button", Theme.upper(Strings.menuShop), Theme.color.gold, UDim2.fromScale(1, 1))
		Theme.keyBadge(b, "E") -- PC only: nil on touch
		b.Activated:Connect(openShop)
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		gui = g
	end)
	prompt.PromptHidden:Connect(hideButton)
	prompt.Triggered:Connect(function(who: Player)
		if who == Players.LocalPlayer then
			openShop()
		end
	end)
	prompt.Destroying:Connect(function()
		wiredPrompts[prompt] = nil
		hideButton()
	end)
end

local function watchStalls()
	workspace.DescendantAdded:Connect(wireStallPrompt)
	task.spawn(function()
		local world = workspace:WaitForChild("World")
		local dens = world:WaitForChild("Dens")
		for _, d in dens:GetDescendants() do
			wireStallPrompt(d)
		end
	end)
end

-- A chunky "SHOP" pill floating above the local player's OWN den stall, so the stall reads from spawn
-- at phone size. Sized in studs (legible at 60+ studs), bobs unless Reduce Motion, hidden while a
-- panel is open or during a raid, and only drawn within MaxDistance (other dens' stalls get none).
local BADGE_STUDS = Vector2.new(20, 7)
local BADGE_LIFT = 4.5 -- studs above the stall centre (just over the roof)
local BADGE_RANGE = 150

local function findMyStall(): BasePart?
	local world = workspace:FindFirstChild("World")
	local dens = world and world:FindFirstChild("Dens")
	if not dens then
		return nil
	end
	for _, den in dens:GetChildren() do
		if den:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId then
			for _, d in den:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "ShopStall" and d:GetAttribute("ShopStall") == true then
					return d
				end
			end
		end
	end
	return nil
end

local function makeBadge(stall: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "ShopStallBadge"
	gui.Adornee = stall
	gui.Size = UDim2.fromScale(BADGE_STUDS.X, BADGE_STUDS.Y)
	gui.SizeOffset = Vector2.zero
	gui.StudsOffsetWorldSpace = Vector3.new(0, BADGE_LIFT, 0)
	gui.AlwaysOnTop = false -- floats clear above the stall; never shows through walls
	gui.MaxDistance = BADGE_RANGE
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Active = false
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.BorderSizePixel = 0
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Theme.color.gold
	Theme.corner(pill, 999)
	Theme.border(pill, "chip")
	Theme.gradient(pill, "gold")
	pill.Parent = gui
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Font = Theme.display
	text.Text = Theme.upper(Strings.menuShop)
	text.TextColor3 = Theme.color.onAccent
	text.TextScaled = true
	text.Size = UDim2.fromScale(0.86, 0.72)
	text.Position = UDim2.fromScale(0.07, 0.14)
	Theme.textStroke(text, 2)
	text.Parent = pill
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

local function watchStallBadge()
	local player = Players.LocalPlayer
	local badge: BillboardGui? = nil
	local panelOpen = false
	MenuController.onChanged(function(open: boolean)
		panelOpen = open
	end)
	task.spawn(function()
		while true do
			if not badge or not badge.Parent or not badge.Adornee or not badge.Adornee:IsDescendantOf(workspace) then
				if badge then
					badge:Destroy()
					badge = nil
				end
				local stall = findMyStall()
				if stall then
					badge = makeBadge(stall)
				end
			end
			task.wait(1)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local b = badge
		if not b then
			return
		end
		local show = not (panelOpen or PadNav.anyOpen() or player:GetAttribute("RaidHudActive") == true)
		-- Step aside while the onboarding hint banner would sit over it (the banner wins the top band).
		local bannerBottom = OnboardingController.bannerBottom()
		local cam = workspace.CurrentCamera
		if show and bannerBottom > 0 and cam and b.Adornee then
			local top = cam:WorldToViewportPoint(b.Adornee.Position + Vector3.new(0, BADGE_LIFT + BADGE_STUDS.Y, 0))
			if top.Z > 0 and top.Y < bannerBottom + 6 then
				show = false
			end
		end
		b.Enabled = show
		local bob = if Theme.reducedMotion() then 0 else math.sin(os.clock() * 2.4) * 0.6
		b.StudsOffsetWorldSpace = Vector3.new(0, BADGE_LIFT + bob, 0)
	end)
end

function ShopController.start()
	LanternBanner.start()
	watchStalls()
	watchStallBadge()
	MenuController.register({
		id = "Shop",
		label = Strings.menuShop,
		color = Ui.COLOR.gold,
		title = Strings.shopTitle,
		build = function(body)
			-- PC: a wider two-column screen (design: PC Shop); phone keeps the narrow list.
			if Theme.keyboardEnabled() and not Theme.touchEnabled() then
				local modal = body.Parent
				local cap = modal and modal:FindFirstChildOfClass("UISizeConstraint")
				if cap then
					cap.MaxSize = Vector2.new(760, 620)
				end
				local list = body:FindFirstChildOfClass("UIListLayout")
				if list then
					list:Destroy()
				end
				local grid = Instance.new("UIGridLayout")
				grid.SortOrder = Enum.SortOrder.LayoutOrder
				grid.CellSize = UDim2.new(0.5, -10, 0, CARD_HEIGHT)
				grid.CellPadding = UDim2.fromOffset(Theme.space.s2, Theme.space.s2)
				grid.Parent = body
			end
			local help = Ui.label(body, Ui.BODY, 15, Ui.COLOR.dim)
			help.Name = "GlowHelp"
			help.LayoutOrder = 0
			help.Size = UDim2.new(1, -8, 0, 40)
			help.TextWrapped = true
			help.TextXAlignment = Enum.TextXAlignment.Left
			help.Text = Strings.shopGlowHelp
			help.ZIndex = 9
			local eggTitle, eggNote, eggButton, eggOdds, eggTag = card(body, "Egg", 1, Ui.COLOR.gold)
			local upTitle, upNote, upButton = card(body, "Upgrade", 2, Ui.COLOR.glow)

			local refreshExtras = buildExtras(body)
			local upHold: string? = nil -- the server's last answer to Upgrade, kept up for 4 s
			local upHoldUntil = 0
			local eggPending, upPending = false, false -- tapped, server not answered (and state not refreshed) yet
			local refresh: () -> ()
			local eggNeedShown = false

			refresh = function()
				local state = DenController.getState()
				if not state then
					return
				end
				refreshExtras(state)
				-- The server's price, display only. nil (no push yet) shows no price and no tag.
				local price = OnboardingController.eggPrice()
				local free = price == 0
				local egg = ShopMath.egg(state.glow, price or 0, free)
				eggTitle.Text = if free then Strings.shopEggFree else Strings.shopEggTitle
				eggTag.Visible = price ~= nil and OnboardingController.starterDeal()
				-- Same next-egg odds as the HUD chip (project rule: odds on screen when buying).
				local tiers, labels = OddsText.next(free)
				eggOdds.Text = Strings.format(Strings.shopOddsLine, {
					odds = table.concat(
						OddsText.parts(tiers, labels, false, function(tier)
							return Theme.color.tier[tier]
						end),
						"  "
					),
				})
				if egg.label == "need" then
					eggNote.Text = Strings.format(Strings.shopNeedGlow, { n = HudMath.abbreviate(egg.missing) })
					eggNeedShown = true
				elseif eggNeedShown then
					eggNeedShown = false
					eggNote.Text = "" -- the "Need N more" line no longer applies
				end
				local eggText = if price == nil then "" else offerText(egg, Strings.shopBuyFor, Strings.shopBuyFree)
				if eggPending then
					Ui.setButton(eggButton, Strings.shopPending, Ui.COLOR.gold, false)
				else
					Ui.setButton(eggButton, eggText, Ui.COLOR.gold, price ~= nil and egg.enabled)
				end

				local up = ShopMath.upgrade(state.glow, Economy.upgradeCost(state.denLevel))
				local holdNote = upHold ~= nil and os.clock() < upHoldUntil
				upTitle.Text = Strings.format(Strings.shopUpgradeTitle, { n = tostring(state.denLevel) })
				if holdNote then
					upNote.Text = upHold :: string -- the server's answer stays up for a few seconds (fixlist 24)
				elseif up.label == "need" then
					upNote.Text = Strings.format(Strings.shopNeedGlow, { n = HudMath.abbreviate(up.missing) })
				else
					upNote.Text = Strings.format(Strings.shopPads, { n = tostring(Economy.padCount(state.denLevel)) })
				end
				if upPending then
					Ui.setButton(upButton, Strings.shopPending, Ui.COLOR.glow, false)
				else
					Ui.setButton(upButton, offerText(up, Strings.shopUpgradeFor, ""), Ui.COLOR.glow, up.enabled)
				end
			end

			eggButton.Activated:Connect(function()
				if eggPending then
					return
				end
				eggPending = true
				refresh() -- "..." and disabled at once, until the server answers and the new Glow is in
				Request.invoke(Net.Requests.BuyEgg, function(_, critter)
					task.delay(0.6, function()
						eggPending = false
						refresh()
					end)
					local species = if type(critter) == "table" then CritterCatalog.get(critter.speciesId) else nil
					if species then
						HatchBus.fire(critter) -- the same hatch popup the HUD's Buy Egg plays
					end
					eggNote.Text = if species
						then Strings.format(Strings.shopHatched, { name = species.name })
						else Strings.shopBuyFailed
				end)
			end)
			upButton.Activated:Connect(function()
				if upPending then
					return
				end
				upPending = true
				refresh()
				Request.invoke(Net.Requests.UpgradeDen, function(_, ok, reason)
					upHold = if ok == true
						then Strings.shopUpgraded
						elseif type(reason) == "string" and reason ~= "" then reason
						else Strings.shopUpgradeFailed
					upHoldUntil = os.clock() + 4
					task.delay(0.6, function()
						upPending = false
						refresh()
					end)
					task.delay(4.1, refresh)
					upNote.Text = if ok == true
						then Strings.shopUpgraded
						elseif type(reason) == "string" and reason ~= "" then reason
						else Strings.shopUpgradeFailed
				end)
			end)
			return refresh
		end,
	})
end

return ShopController
