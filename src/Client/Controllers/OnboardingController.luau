--!strict
--[[
	OnboardingController (owner: ui agent): the first-5-minutes hints (Appendix C).
	One short hint at a time in the top band, from GetOnboarding / OnboardingChanged. The
	server decides every step; this only shows the next one. Words and marker follow the input
	(touch taps Collect; with a keyboard the marker floats over the Glow Jar) and the carry: while
	the tutorial critter is carried the marker points at the player's own den. The marker is a
	pill over the world thing, pinned to a free screen edge when it is off screen. The last step
	("raidLogTip") is the only one the client acknowledges (AckOnboarding). Players with no
	onboarding see nothing. The first-egg call to action is the card in HudController.
	Also hides tutorial StealPrompts that belong to another player.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings")) :: any
local HudLayout = require(Client:WaitForChild("Hud"):WaitForChild("HudLayout"))
local OnboardingMath = require(Client:WaitForChild("Hud"):WaitForChild("OnboardingMath"))
local SettingsState = require(Client:WaitForChild("Hud"):WaitForChild("SettingsState"))
local Request = require(Client:WaitForChild("Request"))
local HudMath = require(Client:WaitForChild("Hud"):WaitForChild("HudMath"))
local DenController = require(script.Parent:WaitForChild("DenController")) :: any
local StealController = require(script.Parent:WaitForChild("StealController"))
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any
local Fx = require(Client:WaitForChild("Ui"):WaitForChild("Fx"))
local Audio = require(Client:WaitForChild("Sound"):WaitForChild("Audio"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))

local TUTORIAL_RAID_ID = "tutorial"
local TUTORIAL_CARRY_UID = "tutorial" -- CarryingUid while the tutorial critter is carried (RaidRules)
local CELEBRATE_SECONDS = 3 -- the FIRST STEAL moment: 0.3 s in, 2.5 s shown, then it shrinks away
local LOAD_TRIES = 6
local BANNER_Y = 8
local BANNER_MIN_H = 40 -- 0.12 of the height, at least this
local ACK_H = 56 -- room for the Got it button
local MARKER_W, MARKER_H = 172, 44
local DESKTOP = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled()) == "desktop"

local OnboardingController = {}

local localPlayer = Players.LocalPlayer
local status: any = nil
local celebrateUntil = 0
local gui: ScreenGui
local banner: Frame
local bannerCap: UISizeConstraint
local text: TextLabel
local gotIt: TextButton
local marker: Frame
local markerTitle: TextLabel
local markerDistance: TextLabel
local markerTail: Frame
local markerLeft: Frame
local markerRight: Frame
local hintArrow: Frame
local bannerH = BANNER_MIN_H
local bannerStroke: UIStroke
local current: string? = nil -- text state last rendered, to skip no-op updates
local blockers: { [string]: boolean } = {} -- screens that cover the top of the screen right now

local function carryingTutorialCritter(): boolean
	return localPlayer:GetAttribute("CarryingUid") == TUTORIAL_CARRY_UID
end

-- Glow in the jar right now, predicted between server pushes (nil before the first den state).
local function storedGlow(): number?
	local state, receivedAt = DenController.getState()
	if not state then
		return nil
	end
	return HudMath.predictStored(state.stored, state.storageCap, state.ratePerSecond, os.clock() - receivedAt)
end

-- Glow short of the paid egg price right now (0 when affordable, free or not known yet).
local function glowMissing(): number
	local state = DenController.getState()
	local price = OnboardingController.eggPrice()
	if not state or not price or price == 0 then
		return 0
	end
	return math.max(0, price - state.glow)
end

-- Banked Glow covers the next egg (false when the price is not known yet).
local function canAffordEgg(): boolean
	local state = DenController.getState()
	local price = OnboardingController.eggPrice()
	return state ~= nil and price ~= nil and state.glow >= price
end

-- Critters the player owns, from the den state (nil before the first push).
local function ownedCritters(): number?
	local state = DenController.getState()
	return if state and state.critters then #state.critters else nil
end

-- True while the character stands inside the footprint of their own den (display only).
local myDen: () -> Instance?
local function insideOwnDen(): boolean
	local den = myDen()
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not (den and den:IsA("Model") and root and root:IsA("BasePart")) then
		return false
	end
	local cf, size = den:GetBoundingBox()
	local rel = cf:PointToObjectSpace(root.Position)
	return math.abs(rel.X) <= size.X / 2 and math.abs(rel.Z) <= size.Z / 2 and math.abs(rel.Y) <= size.Y / 2 + 8
end

local function currentHint(): OnboardingMath.Hint?
	local ctx: OnboardingMath.Context = {
		desktop = DESKTOP,
		carrying = carryingTutorialCritter(),
		stored = storedGlow(),
		inReach = StealController.inReach(),
		inOwnDen = insideOwnDen(),
		glowMissing = glowMissing(),
		critters = ownedCritters(),
		canAfford = canAffordEgg(),
		inRaid = localPlayer:GetAttribute("RaidHudActive") == true,
	}
	return OnboardingMath.hintFor(status, ctx) or OnboardingMath.goalFor(status, ctx)
end

local function isBlocked(): boolean
	for _, on in blockers do
		if on then
			return true
		end
	end
	return false
end

local function fitBanner(ack: boolean?)
	local band = HudLayout.topBand(if DESKTOP then "desktop" else "phone", gui.AbsoluteSize.X)
	bannerH = math.max(BANNER_MIN_H, math.floor(0.12 * gui.AbsoluteSize.Y))
	if ack then
		bannerH = math.max(bannerH, ACK_H)
	end
	banner.Position = UDim2.fromOffset(band.center, BANNER_Y)
	bannerCap.MaxSize = Vector2.new(math.min(420, band.width), bannerH)
	banner.Size = UDim2.new(1, 0, 0, bannerH)
end

local function render()
	local hint = currentHint()
	local celebrating = os.clock() < celebrateUntil
	-- While the FIRST STEAL moment plays the hint banner waits; the raid-log tip follows it.
	if not hint or celebrating or isBlocked() or PadNav.anyOpen() then
		banner.Visible = false
		current = nil
		return
	end
	local message = Strings[hint.stringKey] :: string
	if hint.missing ~= nil then
		message = Strings.format(message, { n = HudMath.abbreviate(hint.missing) })
	end
	local ack = hint.ack
	local key = message .. (if ack then "#ack" else "")
	text.Text = OnboardingMath.highlight(message, Theme.color.goldText:ToHex())
	text.Size = if ack then UDim2.new(1, -150, 1, -6) else UDim2.new(1, -52, 1, -6)
	gotIt.Visible = ack
	fitBanner(ack)
	if key ~= current then
		current = key
		banner.Visible = true
		Ui.pop(banner)
	end
	banner.Visible = true
end

-- The FIRST STEAL moment (GDD "Reward moments"): a full-width gold ribbon slams in, a burst of
-- orange and gold pieces, the jingle, then a card slides up naming the critter and its rate.
-- Display only: the server already granted the critter. Reduce Motion: no slam, burst or slide.
local stealGui: ScreenGui? = nil
local stealToken = 0
local function showFirstSteal(speciesId: any)
	local species = if type(speciesId) == "string" then CritterCatalog.get(speciesId) else nil
	if not stealGui then
		stealGui = Ui.screenGui("FirstSteal", 6, localPlayer:WaitForChild("PlayerGui"))
	end
	local root = stealGui :: ScreenGui
	for _, child in root:GetChildren() do
		child:Destroy()
	end
	stealToken += 1
	local mine = stealToken
	local ribbon = Instance.new("Frame")
	ribbon.Name = "Ribbon"
	ribbon.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Centred in the free band between the left menu stack and the right action column (HudLayout.topBand),
	-- kept narrower than the band so even the slam scale clears both, and below the toast strip.
	local view = gui.AbsoluteSize
	local band = HudLayout.topBand(if DESKTOP then "desktop" else "phone", view.X)
	local bandW = math.max(0.3, band.width / math.max(1, view.X))
	local centerX = band.center / math.max(1, view.X)
	ribbon.Position = UDim2.fromScale(centerX, 0.31)
	ribbon.Size = UDim2.fromScale(bandW * 0.84, 0.16)
	ribbon.BorderSizePixel = 0
	Theme.border(ribbon, "panel")
	Theme.gradient(ribbon, "gold")
	local scale = Instance.new("UIScale")
	scale.Scale = if Theme.reducedMotion() then 1 else 1.12
	scale.Parent = ribbon
	local title = Theme.text(ribbon, Theme.type.hero, Theme.color.ink)
	title.Font = Theme.reward
	Theme.textStroke(title, 4)
	title.Text = Strings.firstSteal
	title.Size = UDim2.fromScale(0.9, 0.84)
	title.Position = UDim2.fromScale(0.05, 0.08)
	ribbon.Parent = root

	local card = Theme.panel(root, "Card", UDim2.fromScale(bandW * 0.8, 0.24), UDim2.fromScale(centerX, 0.5))
	card.AnchorPoint = Vector2.new(0.5, 0)
	local cardScale = Instance.new("UIScale")
	cardScale.Parent = card
	local name = Theme.text(card, Theme.type.title, Theme.color.ink)
	name.Text = if species then Strings.format(Strings.firstStealCard, { name = species.name }) else Strings.obStealDone
	name.Position = UDim2.fromScale(0.04, 0.08)
	name.Size = UDim2.fromScale(0.92, 0.46)
	local rate = Theme.text(card, Theme.type.number, Theme.color.glow)
	rate.Text = if species
		then Strings.format(Strings.ratePerSecond, { rate = tostring(species.glowPerSecond) })
		else ""
	rate.Position = UDim2.fromScale(0.04, 0.55)
	rate.Size = UDim2.fromScale(0.92, 0.36)
	card.Visible = false

	Audio.play("escapeJingle")
	Theme.tween(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	Fx.burst(
		ribbon,
		Vector2.new(0.5, 0.5),
		{ Color3.fromHex("FFB547"), Color3.fromHex("FFE873"), Color3.fromHex("FF6A1F") },
		24,
		1.4
	)
	task.delay(0.3, function()
		if mine ~= stealToken then
			return
		end
		card.Position = UDim2.fromScale(centerX, if Theme.reducedMotion() then 0.5 else 0.6)
		card.Visible = true
		Theme.tween(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(centerX, 0.5),
		})
	end)
	task.delay(CELEBRATE_SECONDS - 0.2, function()
		if mine ~= stealToken then
			return
		end
		Theme.tween(scale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
		Theme.tween(cardScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
	end)
	task.delay(CELEBRATE_SECONDS, function()
		if mine == stealToken then
			root:ClearAllChildren()
		end
	end)
end

local function setStatus(next: any)
	if type(next) ~= "table" then
		return
	end
	status = next
	render()
end

-- The last OnboardingStatus (nil before the first answer), for price labels.
function OnboardingController.getStatus(): any
	return status
end

-- The Glow the next Buy Egg costs, as the server published it (Player attribute "EggPrice", else
-- DenState.eggPrice). 0 = the free rescue egg. nil until the first push. Display only: the
-- client never computes a price.
function OnboardingController.eggPrice(): number?
	local attr = localPlayer:GetAttribute("EggPrice")
	if type(attr) == "number" then
		return attr
	end
	local state = DenController.getState()
	if state and type(state.eggPrice) == "number" then
		return state.eggPrice
	end
	return nil
end

-- True while the server's own onboarding status says the next step is buyEgg, i.e. the egg price
-- shown is the one-time starter deal. Reads status only; no price is computed here.
function OnboardingController.starterDeal(): boolean
	local price = OnboardingController.eggPrice()
	return status ~= nil and status.complete ~= true and status.nextStepId == "buyEgg" and price ~= nil and price > 0
end

-- True once onboarding is finished (the Lockdown button waits for it).
function OnboardingController.isComplete(): boolean
	return OnboardingMath.lockdownVisible(status)
end

-- Y of the hint banner's bottom edge (0 while it is hidden), so the carried-critter pill, timer
-- and toasts can stack under it instead of on top of it.
function OnboardingController.bannerBottom(): number
	return if banner.Visible then BANNER_Y + bannerH else 0
end

-- A screen that covers the top of the screen (the odds panel, a menu, the free-egg card) asks
-- the hint and marker to step aside while it is up.
function OnboardingController.setBlocked(reason: string, on: boolean)
	if blockers[reason] ~= on then
		blockers[reason] = on
		render()
	end
end

-- World objects the marker can float over. Display only.
function myDen(): Instance?
	local world = workspace:FindFirstChild("World")
	local dens = world and world:FindFirstChild("Dens")
	if not dens then
		return nil
	end
	for _, den in dens:GetChildren() do
		if den:GetAttribute("OwnerUserId") == localPlayer.UserId then
			return den
		end
	end
	return nil
end

local function targetPosition(target: OnboardingMath.Target): (Vector3?, string)
	if target == "tutorialDen" then
		local pos = localPlayer:GetAttribute("TutorialDenPosition")
		return if typeof(pos) == "Vector3" then pos + Vector3.new(0, 3, 0) else nil, Strings.obMarkerDen
	end
	local den = myDen()
	if not den then
		return nil, ""
	end
	if target == "jar" then
		local jar = den:FindFirstChild("GlowJar", true)
		return if jar and jar:IsA("BasePart") then jar.Position + Vector3.new(0, 4, 0) else nil, Strings.obMarkerJar
	end
	if den:IsA("Model") then
		return den:GetPivot().Position + Vector3.new(0, 6, 0), Strings.obMarkerHome
	end
	return nil, ""
end

-- Screen rectangle (gui pixels) of the gold SHOP pill or the stall Shop button, if one is showing.
local function shopBadgeRect(camera: Camera, view: Vector2, vp: Vector2): OnboardingMath.Rect?
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end
	local best: OnboardingMath.Rect? = nil
	for _, name in { "ShopStallBadge", "ShopPromptButton" } do
		local g = playerGui:FindFirstChild(name)
		if g and g:IsA("BillboardGui") and g.Enabled and g.Adornee and g.Adornee:IsA("BasePart") then
			local at = camera:WorldToViewportPoint(g.Adornee.Position + g.StudsOffsetWorldSpace)
			if at.Z > 0 then
				local cx = at.X - (vp.X - view.X) / 2
				local cy = at.Y - (vp.Y - view.Y)
				local w = if g.AbsoluteSize.X > 0 then g.AbsoluteSize.X else 150
				local h = if g.AbsoluteSize.Y > 0 then g.AbsoluteSize.Y else 52
				local r: OnboardingMath.Rect =
					{ left = cx - w / 2, right = cx + w / 2, top = cy - h / 2, bottom = cy + h / 2 }
				if not best then
					best = r
				else
					best = {
						left = math.min(best.left, r.left),
						right = math.max(best.right, r.right),
						top = math.min(best.top, r.top),
						bottom = math.max(best.bottom, r.bottom),
					}
				end
			end
		end
	end
	return best
end

-- Floats the marker over the target, or pins it to the nearest free screen edge when the target
-- is off screen or behind a HUD element. Hidden unless the current hint has a target.
local function updateMarker()
	local hint = currentHint()
	local camera = workspace.CurrentCamera
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if
		not (hint and hint.arrow and camera and root and root:IsA("BasePart"))
		or os.clock() < celebrateUntil
		or isBlocked()
	then
		marker.Visible = false
		return
	end
	local pos, name = targetPosition(hint.target)
	if not pos then
		marker.Visible = false
		return
	end
	local offset = pos - root.Position
	local wordKey, studs = OnboardingMath.distanceWord(offset.X, offset.Z)
	-- "Close" while standing in your own den tells the player nothing: hide the marker there.
	if wordKey == "obClose" and insideOwnDen() then
		marker.Visible = false
		return
	end

	-- WorldToViewportPoint is in whole-viewport pixels; the gui starts below the top inset. The
	-- arrow comes from this screen point alone (flipped when the target is behind the camera).
	local view = gui.AbsoluteSize
	local vp = camera.ViewportSize
	-- The second result is "inside the viewport", NOT "in front of the camera": depth (Z) says that.
	local screen = camera:WorldToViewportPoint(pos)
	local inFront = screen.Z > 0
	local sx = screen.X - (vp.X - view.X) / 2
	local sy = screen.Y - (vp.Y - view.Y)
	local viewW, viewH = view.X, view.Y
	local group = HudLayout.leftGroup(if DESKTOP then "desktop" else "phone", viewW, viewH, 5)
	local sideLeft = group.left + math.max(group.stackW, group.pill.w) + 12
	local column =
		HudLayout.actionColumn(if DESKTOP then "desktop" else "phone", viewW, viewH, if DESKTOP then 3 else 4)
	local sideRight = viewW - HudLayout.COLUMN_MARGIN - column.width - 8
	local safe: OnboardingMath.Rect = {
		left = sideLeft + MARKER_W / 2,
		right = sideRight - MARKER_W / 2,
		top = BANNER_Y + bannerH + 8 + MARKER_H / 2 + 12,
		bottom = viewH - 80,
	}
	-- The marker sits above the target point (the tail points down at it).
	local place = OnboardingMath.markerPlacement(sx, sy - MARKER_H / 2 - 12, inFront, viewW, safe)
	local bob = if Theme.reducedMotion() then 0 else math.sin(os.clock() * 4) * 3
	local mx, my = place.x, place.y + (if place.side == "none" then bob else 0)
	-- Never cover the gold SHOP pill / stall Shop button: slide just below it instead.
	local shifted = false
	local pillRect = shopBadgeRect(camera, view, vp)
	if pillRect and mx + MARKER_W / 2 > pillRect.left and mx - MARKER_W / 2 < pillRect.right then
		local top, bottom = my - MARKER_H / 2 - 14, my + MARKER_H / 2
		if bottom > pillRect.top - 4 and top < pillRect.bottom + 4 then
			-- Beside the pill, level with it, never below it where the player's head is (fixlist 40).
			local rightX = pillRect.right + 8 + MARKER_W / 2
			local leftX = pillRect.left - 8 - MARKER_W / 2
			if rightX <= safe.right + MARKER_W / 2 then
				mx = rightX
			else
				mx = math.max(leftX, safe.left - MARKER_W / 2)
			end
			shifted = true
		end
	end
	marker.Position = UDim2.fromOffset(mx, my)
	markerTail.Visible = place.side == "none" and not shifted
	local vertical = place.side == "up" or place.side == "down"
	-- Drawn arrows (no text glyphs): the left one points left or along the vertical edge.
	local vRot = if place.side == "up" then -90 else 90
	markerLeft.Rotation = if vertical then vRot else 180
	markerRight.Rotation = if vertical then vRot else 0
	markerLeft.Visible = place.side == "left" or vertical
	markerRight.Visible = place.side == "right" or vertical
	markerTitle.Text = name
	-- Target behind the camera: say so in words ("Turn around"), the arrows show which way.
	markerDistance.Text = if not inFront
		then Strings.obTurnAround
		elseif wordKey then Strings[wordKey] :: string
		else Strings.format(Strings.obDistance, { n = tostring(studs) })
	marker.Visible = true
end

local function build()
	gui = Ui.screenGui("Onboarding", 2, localPlayer:WaitForChild("PlayerGui"))
	banner = Instance.new("Frame")
	banner.Name = "Hint"
	banner.Size = UDim2.new(1, 0, 0, BANNER_MIN_H)
	banner.Position = UDim2.fromOffset(0, BANNER_Y)
	banner.BackgroundColor3 = Theme.color.panelSunken
	banner.BorderSizePixel = 0
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Visible = false
	Theme.scaleCorner(banner, Theme.CORNER.pill)
	bannerStroke = Theme.outline(banner, 3, Theme.color.goldText)
	bannerStroke.Parent = banner
	banner.Parent = gui
	Theme.shadow(banner, UDim.new(0.5, 0))
	bannerCap = Instance.new("UISizeConstraint")
	bannerCap.MaxSize = Vector2.new(420, BANNER_MIN_H)
	bannerCap.Parent = banner
	-- A small drawn arrow on the left that bobs (still under Reduce Motion).
	local arrowBox = Instance.new("Frame")
	arrowBox.Name = "ArrowBox"
	arrowBox.BackgroundTransparency = 1
	arrowBox.Active = false
	arrowBox.AnchorPoint = Vector2.new(0, 0.5)
	arrowBox.Position = UDim2.new(0, 12, 0.5, 0)
	arrowBox.Size = UDim2.fromOffset(26, 26)
	arrowBox.Parent = banner
	hintArrow = Theme.icon("arrow", arrowBox, Theme.color.goldText)
	text = Theme.bodyText(banner, 18, Ui.COLOR.text, true)
	text.RichText = true
	text.Position = UDim2.fromOffset(44, 3)
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	gotIt = Ui.button(banner, "GotIt", Strings.obGotIt, Theme.color.info, UDim2.fromOffset(96, 44))
	gotIt.AnchorPoint = Vector2.new(1, 0.5)
	gotIt.Position = UDim2.new(1, -8, 0.5, 0)
	gotIt.Visible = false

	-- The marker: a gold pill with the place's name and the distance, a tail pointing down at the
	-- target, and chevrons on the ends when it is pinned to a side edge. It floats over the world
	-- thing itself (never over the player's body).
	marker = Instance.new("Frame")
	marker.Name = "Marker"
	marker.BackgroundTransparency = 1
	marker.Size = UDim2.fromOffset(MARKER_W, MARKER_H)
	marker.AnchorPoint = Vector2.new(0.5, 0.5)
	marker.Visible = false
	marker.Parent = gui
	markerTail = Instance.new("Frame")
	markerTail.Name = "Tail"
	markerTail.Size = UDim2.fromOffset(16, 16)
	markerTail.AnchorPoint = Vector2.new(0.5, 0.5)
	markerTail.Position = UDim2.fromScale(0.5, 1)
	markerTail.Rotation = 45
	markerTail.BackgroundColor3 = Theme.color.goldText
	markerTail.BorderSizePixel = 0
	markerTail.ZIndex = 1
	markerTail.Parent = marker
	local pill = Theme.panel(marker, "Pill", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	pill.ZIndex = 2
	local pillRim = pill:FindFirstChildOfClass("UIStroke")
	if pillRim then
		pillRim.Color = Theme.color.goldText
	end
	markerTitle = Ui.label(pill, Ui.DISPLAY, 20, Theme.color.goldText)
	markerTitle.Size = UDim2.new(1, -44, 0.55, 0)
	markerTitle.Position = UDim2.fromOffset(22, 2)
	markerTitle.ZIndex = 3
	markerDistance = Ui.label(pill, Ui.BODY, 14, Ui.COLOR.text)
	markerDistance.Size = UDim2.new(1, -44, 0.4, 0)
	markerDistance.Position = UDim2.new(0, 22, 0.58, 0)
	markerDistance.ZIndex = 3
	local function chevron(name: string, x: number): Frame
		local box = Instance.new("Frame")
		box.Name = name
		box.BackgroundTransparency = 1
		box.Active = false
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Size = UDim2.fromOffset(20, 20)
		box.Position = UDim2.new(x, if x == 0 then 14 else -14, 0.5, 0)
		box.ZIndex = 3
		box.Visible = false
		Theme.icon("arrow", box, Theme.color.goldText)
		box.Parent = pill
		return box
	end
	markerLeft = chevron("Left", 0)
	markerRight = chevron("Right", 1)

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fitBanner(gotIt.Visible)
	end)
	fitBanner(false)

	gotIt.Activated:Connect(function()
		local hint = currentHint()
		if not hint or not hint.ack then
			return
		end
		Request.invoke(Net.Requests.AckOnboarding, function(ok, result)
			if ok and result == true then
				-- The server pushes OnboardingChanged too; hide now so a slow push never leaves it up.
				setStatus({ step = 6, complete = true })
			end
		end, hint.stepId)
	end)
end

-- Tutorial dens are per player; only the owner may see and use the prompt. The server already
-- refuses anyone else; this just removes the prompt from view.
local function hideForeignPrompt(prompt: ProximityPrompt)
	local function apply()
		local model = prompt:FindFirstAncestorWhichIsA("Model")
		local owner = if model then model:GetAttribute("OwnerUserId") else nil
		if type(owner) == "number" and owner ~= localPlayer.UserId and prompt.Enabled then
			prompt.Enabled = false
		end
	end
	apply()
	prompt:GetPropertyChangedSignal("Enabled"):Connect(apply)
end

local function watchTutorialDens(folder: Instance)
	for _, d in folder:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "StealPrompt" then
			hideForeignPrompt(d)
		end
	end
	folder.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") and d.Name == "StealPrompt" then
			task.defer(hideForeignPrompt, d)
		end
	end)
end

function OnboardingController.start()
	build()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local changed = remotes:WaitForChild(Net.Pushes.OnboardingChanged) :: RemoteEvent
	changed.OnClientEvent:Connect(setStatus)

	local ended = remotes:WaitForChild(Net.Pushes.RaidEnded) :: RemoteEvent
	ended.OnClientEvent:Connect(function(payload: any)
		if type(payload) == "table" and payload.raidId == TUTORIAL_RAID_ID and payload.escaped == true then
			celebrateUntil = os.clock() + CELEBRATE_SECONDS
			showFirstSteal(payload.speciesId)
			render()
			task.delay(CELEBRATE_SECONDS, render)
		end
	end)

	task.spawn(function()
		for attempt = 1, LOAD_TRIES do
			local done = false
			Request.invoke(Net.Requests.GetOnboarding, function(ok, result)
				if ok and type(result) == "table" then
					if status == nil then -- a push that already arrived is newer
						setStatus(result)
					end
					done = true
				end
			end)
			-- Request.invoke answers on its own thread; wait for it (the server waits up to 20 s).
			local waited = 0
			while not done and waited < 25 and Request.isBusy(Net.Requests.GetOnboarding) do
				task.wait(0.25)
				waited += 0.25
			end
			if done or status ~= nil then
				return
			end
			task.wait(SettingsState.retryDelay(attempt))
		end
	end)

	RunService.RenderStepped:Connect(updateMarker)
	RunService.RenderStepped:Connect(function()
		if banner.Visible and not Theme.reducedMotion() then
			hintArrow.Position = UDim2.fromOffset(math.sin(os.clock() * 5) * 3, 0)
		else
			hintArrow.Position = UDim2.new()
		end
	end)
	-- The jar fills while the player waits: re-pick the Collect hint a few times a second.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			render()
		end
	end)
	localPlayer:GetAttributeChangedSignal("CarryingUid"):Connect(render)
	PadNav.onOpenChanged(render) -- the hint hides under any open panel
	-- The raid HUD owns the top band during a raid: the hint and marker step aside, then return.
	local function syncRaid()
		OnboardingController.setBlocked("raid", localPlayer:GetAttribute("RaidHudActive") == true)
	end
	localPlayer:GetAttributeChangedSignal("RaidHudActive"):Connect(syncRaid)
	syncRaid()
	local menu = require(script.Parent:WaitForChild("MenuController")) :: any
	menu.onChanged(function(open: boolean)
		OnboardingController.setBlocked("menu", open)
	end)

	task.spawn(function()
		local dens = workspace:WaitForChild("TutorialDens", 60)
		if dens then
			watchTutorialDens(dens)
		end
	end)
end

return OnboardingController
