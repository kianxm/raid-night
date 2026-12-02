--!strict
--[[
	HudController (owner: ui agent)

	Phone-first HUD: Glow counter, den storage bar (locally predicted between server pushes),
	carried-critter indicator, and a right-edge column of thumb buttons (Collect, Buy Egg,
	Lockdown). It only renders and requests; the server decides every outcome.

	Layout (landscape phone): top-left Glow + storage (under Roblox's top bar), top-center carried
	critter, right column sits above the default jump button. Left/bottom-left stays clear for the
	thumbstick.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any

local Hud = script.Parent.Parent:WaitForChild("Hud")
local Ui = require(script.Parent.Parent:WaitForChild("Raid"):WaitForChild("Ui"))
local Strings = require(Hud:WaitForChild("Strings"))
local HudMath = require(Hud:WaitForChild("HudMath"))
local HudLayout = require(Hud:WaitForChild("HudLayout"))
local PadNav = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("PadNav"))
local OddsText = require(Hud:WaitForChild("OddsText"))
local HatchBus = require(Hud:WaitForChild("HatchBus"))
local CritterViewport = require(Hud:WaitForChild("CritterViewport"))
local ShopMath = require(Hud:WaitForChild("ShopMath"))
local Theme = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Theme"))
local OnboardingController = require(script.Parent:WaitForChild("OnboardingController")) :: any
local DenController = require(script.Parent:WaitForChild("DenController")) :: any
local StealController = require(script.Parent:WaitForChild("StealController"))
local Fx = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Fx"))

local LOCKDOWN_REMOTE = Net.Requests.Lockdown
local TOAST_SECONDS = 4
local BANNER_SECONDS = 6
local TOAST_Y = 8 -- placeholders: render() restacks every top-centre element each tick
local TIMER_Y = 8

local C = Theme.color
local COLOR = {
	panel = C.panel,
	outline = C.night900,
	text = C.ink,
	glow = C.glow,
	collect = C.go,
	collectFull = C.gold,
	buy = C.gold,
	lock = C.lock,
	disabled = C.disabled,
}
local DISPLAY_FONT = Theme.display
local BODY_FONT = Theme.body
local MODE = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled())
local DESKTOP = MODE == "desktop"

local HudController = {}

local player = Players.LocalPlayer
local remotes: Instance

local label, panel = Ui.label, Ui.panel

-- One wide action button (F24): icon on the left, a `button` title over a smaller sub-label. Heights
-- come from HudLayout.actionColumn (never under 44 px for thumbs). `bar` adds a thin fill along the
-- bottom edge (Collect's storage bar).
local function makeButton(
	parent: Instance,
	name: string,
	order: number,
	color: Color3,
	iconName: string,
	withBar: boolean?
)
	local b = Theme.button(parent, name, "", color, UDim2.new(1, 0, 0, 52))
	b.LayoutOrder = order
	local iconBox = Instance.new("Frame")
	iconBox.Name = "IconBox"
	iconBox.BackgroundTransparency = 1
	iconBox.Active = false
	iconBox.AnchorPoint = Vector2.new(0, 0.5)
	iconBox.Position = UDim2.new(0, 8, 0.45, 0)
	iconBox.Size = UDim2.fromScale(0.28, 0.7)
	iconBox.Parent = b
	local iconAspect = Instance.new("UIAspectRatioConstraint")
	iconAspect.AspectRatio = 1
	iconAspect.Parent = iconBox
	local ic = Theme.icon(iconName, iconBox, Color3.new(1, 1, 1))
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	local title = b:FindFirstChild("Title") :: TextLabel
	title.Size = UDim2.new(0.68, -4, 0.42, 0)
	title.Position = UDim2.fromScale(0.3, 0.01)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local sub = Theme.bodyText(b, Theme.type.label, COLOR.text, true)
	sub.Name = "Sub"
	sub.Size = UDim2.new(0.68, -4, 0.38, 0)
	sub.Position = UDim2.fromScale(0.3, 0.42)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	local bar: Theme.Bar? = nil
	if withBar then
		local br = Theme.bar(b, "StorageBar", 6)
		br.track.AnchorPoint = Vector2.new(0, 1)
		br.track.Position = UDim2.new(0.3, 0, 1, -3)
		br.track.Size = UDim2.new(0.68, -4, 0, 5)
		br.track.ZIndex = b.ZIndex + 2
		br.fill.ZIndex = b.ZIndex + 3
		bar = br
	end
	return b, title, sub, bar
end

-- The odds of the next bought egg (shared with the Shop egg card; Economy helpers only, D-028).
local nextOdds = OddsText.next

-- One odds row: tier tag, Glow/s range, chance; species names under it. Tiers an egg cannot
-- roll yet are shown dimmed so nothing is a surprise (design: Egg odds).
local function oddsRow(parent: Instance, order: number, tier: string, rate: string, chance: string?, names: string?)
	local row = Instance.new("Frame")
	row.Name = tier
	row.LayoutOrder = order
	row.Size = UDim2.fromScale(1, 0)
	row.Parent = parent
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundColor3 = if chance then C.panelRaised else C.panelSunken
	row.BackgroundTransparency = if chance then 0 else 0.45
	row.BorderSizePixel = 0
	row.ZIndex = 9
	Theme.corner(row, Theme.radius.md)
	Theme.padding(row, Theme.space.s2, Theme.space.s1)
	local col = Instance.new("UIListLayout")
	col.SortOrder = Enum.SortOrder.LayoutOrder
	col.Parent = row
	local top = Instance.new("Frame")
	top.BackgroundTransparency = 1
	top.Size = UDim2.new(1, 0, 0, 26)
	top.ZIndex = 9
	top.Parent = row
	local tag, tagText = Theme.chip(top, "Tag", tier, C.tier[tier] or C.line, C.onAccent)
	tag.Size = UDim2.new(0, 92, 1, -2)
	tag.Position = UDim2.fromOffset(0, 1)
	tag.ZIndex = 9
	tagText.ZIndex = 10
	tagText.TextColor3 = C.onAccent
	local rateText = Theme.bodyText(top, Theme.type.caption, C.inkDim)
	rateText.Text = rate
	rateText.TextXAlignment = Enum.TextXAlignment.Left
	local pctWidth = if chance then 70 else 100
	rateText.Size = UDim2.new(1, -(104 + pctWidth), 1, 0)
	rateText.Position = UDim2.fromOffset(100, 0)
	rateText.ZIndex = 10
	local pct = Theme.text(top, Theme.type.numberSm, if chance then C.ink else C.inkMute)
	pct.Text = chance or Strings.oddsNotInEggs
	pct.Font = if chance then DISPLAY_FONT else BODY_FONT
	pct.TextXAlignment = Enum.TextXAlignment.Right
	pct.Size = UDim2.new(0, pctWidth, 1, 0)
	pct.Position = UDim2.new(1, -pctWidth, 0, 0)
	pct.ZIndex = 10
	if names then
		local n = Theme.bodyText(row, Theme.type.caption, C.inkDim)
		n.TextScaled = false
		n.TextSize = Theme.type.caption
		n.TextWrapped = true
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.Size = UDim2.fromScale(1, 0)
		n.AutomaticSize = Enum.AutomaticSize.Y
		n.Text = names
		n.ZIndex = 10
		n.LayoutOrder = 2
	end
end

local function fillOdds(body: Frame, tiers: { { tier: string, chance: number } }, labels: { string }, rescue: boolean)
	for _, child in body:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	local note = Theme.bodyText(body, Theme.type.caption, C.inkDim)
	note.TextScaled = false
	note.TextSize = Theme.type.caption
	note.TextWrapped = true
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.Size = UDim2.fromScale(1, 0)
	note.AutomaticSize = Enum.AutomaticSize.Y
	note.Text = (if rescue then Strings.oddsRescue else Strings.oddsEqual) .. "."
	note.ZIndex = 9
	local live: { [string]: boolean } = {}
	for i, t in tiers do
		live[t.tier] = true
		local species = Economy.speciesOdds(t.tier)
		local names = {}
		for _, sp in species do
			local info = CritterCatalog.get(sp.speciesId)
			table.insert(names, if info then info.name else "?")
		end
		local each = if #species > 0
			then `{table.concat(names, ", ")} ({Strings.format(Strings.oddsEach, { pct = HudMath.eachLabel(#species) })})`
			else nil
		local range = CritterCatalog.TIER_GLOW_RANGE[t.tier]
		oddsRow(
			body,
			i,
			t.tier,
			Strings.format(Strings.oddsGlowRate, { lo = tostring(range[1]), hi = tostring(range[2]) }),
			labels[i],
			each
		)
	end
	local order = #tiers
	for _, tier in CritterCatalog.TIER_ORDER do
		if tier ~= "Secret" and not live[tier] then
			order += 1
			local range = CritterCatalog.TIER_GLOW_RANGE[tier]
			oddsRow(
				body,
				order,
				tier,
				Strings.format(Strings.oddsGlowRate, { lo = tostring(range[1]), hi = tostring(range[2]) }),
				nil,
				nil
			)
		end
	end
end

local function setEnabled(b: TextButton, enabled: boolean, color: Color3)
	b.BackgroundColor3 = if enabled then color else COLOR.disabled
	b.Active = enabled
	local ink = if enabled then C.onAccent else C.onDisabled
	for _, name in { "Title", "Sub" } do
		local l = b:FindFirstChild(name)
		if l and l:IsA("TextLabel") then
			l.TextColor3 = ink
		end
	end
end

local function build(): { [string]: any }
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	-- ScreenInsets supersedes IgnoreGuiInset. CoreUISafeInsets keeps content clear of the
	-- Roblox top bar and also covers device notches and rounded corners.
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Glow counter (F24): a pill directly under the left menu stack (MenuController draws the stack
	-- from the same HudLayout.leftGroup), so the top left is empty. The orb overlaps its left end at
	-- 1.25x the pill height; the number is white with a stroke, the rate "+3 Glow/s" glow cyan. It
	-- is the BANKED Glow; Glow waiting in the jar is on the Collect button.
	local pill = Instance.new("Frame")
	pill.Name = "GlowPill"
	pill.BackgroundColor3 = C.panelSunken
	pill.BorderSizePixel = 0
	Theme.scaleCorner(pill, Theme.CORNER.pill)
	Theme.border(pill, "chip")
	pill.Parent = gui
	Theme.shadow(pill, UDim.new(0.5, 0))
	local orb = Theme.orb(pill, 40)
	orb.AnchorPoint = Vector2.new(0, 0.5)
	orb.Position = UDim2.new(0, -4, 0.5, 0)
	orb.ZIndex = 3
	local glowText = label(pill, DISPLAY_FONT, Theme.type.number)
	glowText.Name = "Number"
	glowText.TextColor3 = C.ink
	glowText.TextXAlignment = Enum.TextXAlignment.Left
	glowText.ZIndex = 2
	local rateText = label(pill, DISPLAY_FONT, Theme.type.iconLabel, C.glowText)
	rateText.Name = "Rate"
	rateText.TextXAlignment = Enum.TextXAlignment.Right
	rateText.ZIndex = 2
	local function fitPill()
		local view = gui.AbsoluteSize
		local g = HudLayout.leftGroup(MODE, view.X, view.Y, 5)
		pill.Position = UDim2.fromOffset(g.pill.x, g.pill.y)
		pill.Size = UDim2.fromOffset(g.pill.w, g.pill.h)
		local d = math.floor(g.pill.h * 1.25)
		orb.Size = UDim2.fromOffset(d, d)
		local pad = d + 2
		glowText.Position = UDim2.fromOffset(pad, 1)
		glowText.Size = UDim2.fromOffset(g.pill.w - pad - 8, math.floor(g.pill.h * 0.58))
		rateText.Position = UDim2.fromOffset(pad, math.floor(g.pill.h * 0.56))
		rateText.Size = UDim2.fromOffset(g.pill.w - pad - 8, math.floor(g.pill.h * 0.42))
	end
	fitPill()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPill)

	-- Top-center: carried critter (hidden unless carrying).
	local carry = panel(gui, "Carrying", UDim2.fromOffset(220, 40), UDim2.fromOffset(0, 8))
	carry.AnchorPoint = Vector2.new(0.5, 0)
	carry.Visible = false
	local carryText = label(carry, DISPLAY_FONT, 22)
	carryText.Size = UDim2.new(1, -16, 1, 0)
	carryText.Position = UDim2.fromOffset(8, 0)

	-- Short toast under the carried pill (raid alerts, Lockdown result). The text colour carries
	-- the kind (toast kinds in the design system: gold default, go, lock); the sub line is dim.
	-- Own ScreenGui above Onboarding (DisplayOrder 2) so the toast is never covered by the hint
	-- banner; same insets as Hud, so render() positions it in the same coordinates.
	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "HudToast"
	toastGui.ResetOnSpawn = false
	toastGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	toastGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	toastGui.DisplayOrder = 8
	toastGui.Parent = player:WaitForChild("PlayerGui")
	local toast = panel(toastGui, "Toast", UDim2.fromOffset(280, 40), UDim2.fromOffset(0, TOAST_Y))
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Visible = false
	toast.ZIndex = 5
	local toastText = label(toast, DISPLAY_FONT, Theme.type.buttonText - 2, C.gold)
	toastText.Size = UDim2.new(1, -16, 1, 0)
	toastText.Position = UDim2.fromOffset(8, 0)
	toastText.ZIndex = 6
	local toastSub = label(toast, BODY_FONT, Theme.type.caption + 2, C.inkDim)
	toastSub.Name = "Sub"
	toastSub.Size = UDim2.new(1, -16, 0, 22)
	toastSub.Position = UDim2.fromOffset(8, 32)
	toastSub.ZIndex = 6
	toastSub.Visible = false

	-- Breach banner (Breach.dc.html): the only pulsing element. Siren tile, revenge title, one
	-- dim line. Top-centre, over the carried pill, which a defender is not showing.
	local bannerWidth = if DESKTOP then 560 else 430
	local banner = panel(gui, "Breach", UDim2.new(1, 0, 0, 64), UDim2.fromOffset(0, 8))
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Visible = false
	banner.ZIndex = 7
	local bannerCap = Instance.new("UISizeConstraint")
	bannerCap.MaxSize = Vector2.new(bannerWidth, 64)
	bannerCap.Parent = banner
	local bannerRim = banner:FindFirstChildOfClass("UIStroke") :: UIStroke
	bannerRim.Thickness = Theme.stroke.heavy
	local siren = Instance.new("Frame")
	siren.Name = "Siren"
	siren.Size = UDim2.fromOffset(44, 44)
	siren.Position = UDim2.new(0, 8, 0.5, -22)
	siren.BackgroundColor3 = C.revenge
	siren.BorderSizePixel = 0
	siren.ZIndex = 8
	Theme.corner(siren, Theme.radius.lg)
	Theme.outline(siren, Theme.stroke.normal)
	Theme.gradient(siren, 0.2)
	siren.Parent = banner
	local sirenMark = label(siren, DISPLAY_FONT, Theme.type.titleLg, C.onAccent)
	sirenMark.Text = "!"
	sirenMark.ZIndex = 9
	local bannerTitle = label(banner, DISPLAY_FONT, Theme.type.title - 2, C.revenge)
	bannerTitle.Name = "Title"
	bannerTitle.Size = UDim2.new(1, -72, 0, 28)
	bannerTitle.Position = UDim2.fromOffset(60, 6)
	bannerTitle.TextXAlignment = Enum.TextXAlignment.Left
	bannerTitle.ZIndex = 8
	local bannerSub = label(banner, BODY_FONT, Theme.type.label, C.inkDim)
	bannerSub.Name = "Sub"
	bannerSub.Size = UDim2.new(1, -72, 0, 22)
	bannerSub.Position = UDim2.fromOffset(60, 36)
	bannerSub.TextXAlignment = Enum.TextXAlignment.Left
	bannerSub.ZIndex = 8

	-- Lockdown timer (Lockdown.dc.html): lock-purple pill, top-centre, only while sealed.
	local timer = panel(gui, "LockdownTimer", UDim2.fromOffset(250, 40), UDim2.fromOffset(0, TIMER_Y))
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Visible = false
	timer.ZIndex = 4
	(timer:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = C.lock
	local timerTitle = label(timer, DISPLAY_FONT, Theme.type.buttonText - 2, C.lock)
	timerTitle.Size = UDim2.new(1, -90, 1, 0)
	timerTitle.Position = UDim2.fromOffset(12, 0)
	timerTitle.TextXAlignment = Enum.TextXAlignment.Left
	timerTitle.ZIndex = 5
	local timerClock = label(timer, DISPLAY_FONT, Theme.type.number - 4, C.ink)
	timerClock.Size = UDim2.fromOffset(72, 40)
	timerClock.Position = UDim2.new(1, -80, 0, 0)
	timerClock.TextXAlignment = Enum.TextXAlignment.Right
	timerClock.ZIndex = 5

	-- Right column, above the default jump button (bottom ~100 px stays clear on phone). Heights and
	-- width come from HudLayout.actionColumn so 3 or 4 buttons plus the odds well always fit.
	local lockShown = false -- Lockdown waits until onboarding is complete
	local COLUMN_BUTTONS = if DESKTOP then 3 else 4 -- phone adds Steal
	local column = Instance.new("Frame")
	column.Name = "Actions"
	column.AnchorPoint = Vector2.new(1, 1)
	column.Size = UDim2.fromOffset(176, 0)
	column.AutomaticSize = Enum.AutomaticSize.Y
	column.BackgroundTransparency = 1
	column.Parent = gui
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Padding = UDim.new(0, 8)
	list.Parent = column

	local compactOdds = true
	local oddsTextSize = 14
	local function applyLayout()
		local view = gui.AbsoluteSize
		local layout = HudLayout.actionColumn(MODE, view.X, view.Y, COLUMN_BUTTONS)
		column.Position = UDim2.new(1, -HudLayout.COLUMN_MARGIN, 1, -layout.reserve)
		column.Size = UDim2.fromOffset(layout.width, 0)
		list.Padding = UDim.new(0, layout.gap)
		compactOdds = layout.compact
		oddsTextSize = if layout.compact then 14 else 16
		for _, child in column:GetChildren() do
			if child:IsA("TextButton") then
				if child.Name == "OddsChip" then
					child.Size = UDim2.new(1, 0, 0, layout.well)
					local t = child:FindFirstChild("Text", true) :: TextLabel?
					if t then
						t.TextSize = oddsTextSize
					end
				else
					child.Size = UDim2.new(1, 0, 0, layout.btn)
					if child.Name == "Lockdown" then
						child.Visible = lockShown
					end
				end
			end
		end
	end

	local collect, collectTitle, collectSub, collectBar = makeButton(column, "Collect", 4, COLOR.collect, "jar", true)
	local buy, buyTitle, buySub = makeButton(column, "BuyEgg", 3, COLOR.buy, "egg")
	local lock, lockTitle, lockSub = makeButton(column, "Lockdown", 1, COLOR.lock, "padlock")
	lock.Visible = false
	-- The price shows with a small Glow orb; it hides when the label is empty or "Free".
	local buyOrb = Theme.orb(buy, 16)
	buyOrb.AnchorPoint = Vector2.new(0, 0.5)
	buyOrb.Position = UDim2.fromScale(0.3, 0.66) -- same left edge as the label; the price text shifts right of it
	buyOrb.ZIndex = buy.ZIndex + 3
	buyOrb.Visible = false
	-- On-screen Steal hold button (touch only, top of the column so nothing below it shifts when it
	-- appears). StealController shows it while a StealPrompt is in reach and drives that prompt. While
	-- held, the whole face fills left to right AND a bar along the bottom fills, with the seconds left.
	if not DESKTOP then
		local stealBtn, stealTitle, stealSub, stealBar = makeButton(column, "Steal", 0, C.raid, "bolt", true)
		stealTitle.Text = Strings.steal
		stealSub.Text = Strings.stealHold
		local stealFill = Instance.new("Frame")
		stealFill.Name = "HoldFill"
		stealFill.Size = UDim2.fromScale(0, 1)
		stealFill.BackgroundColor3 = C.ink
		stealFill.BackgroundTransparency = 0.6
		stealFill.BorderSizePixel = 0
		stealFill.Active = false
		stealFill.ZIndex = stealBtn.ZIndex + 1
		Theme.scaleCorner(stealFill, Theme.CORNER.button)
		stealFill.Parent = stealBtn:FindFirstChild("Face")
		stealBtn.Visible = false
		StealController.attach(stealBtn, stealFill, stealSub, if stealBar then stealBar.fill else nil)
	end

	-- Odds well above Buy Egg (display only): a sunken well with the legend word "Odds" on its top
	-- edge and every tier with its percentage at 14 px or more, the tier letter (or word on PC) in
	-- its tier colour. Tapping it opens the species panel. Free to open; it never costs anything.
	local oddsChip = Instance.new("TextButton")
	oddsChip.Name = "OddsChip"
	oddsChip.LayoutOrder = 2
	oddsChip.Size = UDim2.new(1, 0, 0, 63)
	oddsChip.BackgroundTransparency = 1
	oddsChip.AutoButtonColor = false
	oddsChip.Text = ""
	oddsChip.Active = true
	Theme.scaleCorner(oddsChip, Theme.CORNER.card)
	local well = Instance.new("Frame")
	well.Name = "Well"
	well.Size = UDim2.new(1, 0, 1, -6)
	well.Position = UDim2.fromOffset(0, 6)
	well.BackgroundColor3 = C.panelSunken
	well.BorderSizePixel = 0
	well.Active = false
	Theme.scaleCorner(well, Theme.CORNER.card)
	local wellRim = Theme.border(well, "card")
	well.Parent = oddsChip
	local oddsText = Theme.bodyText(well, 14, C.ink, true)
	oddsText.Name = "Text"
	oddsText.TextScaled = false
	oddsText.TextSize = 14
	oddsText.RichText = true
	oddsText.TextWrapped = true
	oddsText.LineHeight = 1.0
	oddsText.TextXAlignment = Enum.TextXAlignment.Center
	oddsText.TextYAlignment = Enum.TextYAlignment.Center
	oddsText.Size = UDim2.new(1, -10, 1, -16)
	oddsText.Position = UDim2.fromOffset(5, 13) -- clear of the "Odds" tag hanging over the top edge
	local oddsMeasure = Instance.new("TextLabel") -- invisible: measures whether full tier names fit
	oddsMeasure.Name = "OddsMeasure"
	oddsMeasure.BackgroundTransparency = 1
	oddsMeasure.TextTransparency = 1
	oddsMeasure.TextWrapped = false
	oddsMeasure.LineHeight = 1.0
	oddsMeasure.Active = false
	oddsMeasure.Interactable = false
	oddsMeasure.Parent = well
	local legend, legendText = Theme.chip(oddsChip, "Legend", Strings.odds, C.panelSunken, C.ink)
	legend.AnchorPoint = Vector2.new(0.5, 0)
	legend.Position = UDim2.new(0.5, 0, 0, -6)
	legend.Size = UDim2.fromOffset(60, 20)
	legend.ZIndex = 3
	legendText.ZIndex = 4
	oddsChip.Parent = column
	Theme.feedback(oddsChip)
	oddsChip.MouseEnter:Connect(function()
		wellRim.Color = C.ink
	end)
	oddsChip.MouseLeave:Connect(function()
		wellRim.Color = C.outline
	end)
	applyLayout()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)

	-- Odds panel: centered popup (gold accent, ribbon-less), scrolls, 48 px close button.
	local oddsPanel = panel(gui, "OddsPanel", UDim2.new(0, 340, 0.86, 0), UDim2.fromScale(0.5, 0.5))
	oddsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	oddsPanel.Visible = false
	oddsPanel.ZIndex = 8
	local oddsRim = oddsPanel:FindFirstChildOfClass("UIStroke")
	if oddsRim then
		oddsRim.Thickness = Theme.stroke.heavy
	end
	local oddsCorner = oddsPanel:FindFirstChildOfClass("UICorner")
	if oddsCorner then
		oddsCorner.CornerRadius = UDim.new(0, Theme.radius.xl2)
	end
	local oddsRibbon, oddsTitle = Theme.ribbon(oddsPanel, Strings.oddsTitle, C.gold)
	oddsRibbon.ZIndex = 10
	oddsTitle.ZIndex = 11
	local oddsSub = Theme.bodyText(oddsPanel, Theme.type.label, C.inkDim)
	oddsSub.Size = UDim2.new(1, -16, 0, 18)
	oddsSub.Position = UDim2.fromOffset(8, 28)
	oddsSub.TextXAlignment = Enum.TextXAlignment.Left
	oddsSub.Text = Strings.oddsSub
	oddsSub.ZIndex = 9
	local oddsScroll = Instance.new("ScrollingFrame")
	oddsScroll.BackgroundTransparency = 1
	oddsScroll.BorderSizePixel = 0
	oddsScroll.Size = UDim2.new(1, -16, 1, -84)
	oddsScroll.Position = UDim2.fromOffset(8, 52)
	oddsScroll.CanvasSize = UDim2.new()
	oddsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	oddsScroll.ScrollBarThickness = 6
	oddsScroll.ZIndex = 9
	oddsScroll.Parent = oddsPanel
	Ui.scrollCue(oddsScroll, C.panel, nil)
	local oddsBody = Instance.new("Frame")
	oddsBody.Name = "OddsBody"
	oddsBody.BackgroundTransparency = 1
	oddsBody.Size = UDim2.new(1, -8, 0, 0)
	oddsBody.AutomaticSize = Enum.AutomaticSize.Y
	oddsBody.ZIndex = 9
	oddsBody.Parent = oddsScroll
	local oddsList = Instance.new("UIListLayout")
	oddsList.SortOrder = Enum.SortOrder.LayoutOrder
	oddsList.Padding = UDim.new(0, Theme.space.s1)
	oddsList.Parent = oddsBody
	local oddsClose = Theme.closeX(oddsPanel)
	oddsClose.ZIndex = 12
	for _, d in oddsClose:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 13
		end
	end

	-- PC: the egg is its own screen (design: PC egg conveyor + odds). The odds column stays on
	-- the same screen as the buy button; a wider panel, key 1 opens it.
	local oddsBuy: TextButton? = nil
	local oddsNeed: TextLabel? = nil
	if DESKTOP then
		oddsTitle.Text = Strings.shopEggTitle
		oddsScroll.Size = UDim2.new(1, -16, 1, -168)
		local buyBtn = Theme.button(oddsPanel, "Buy", "", C.gold, UDim2.new(1, -16, 0, 56))
		buyBtn.AnchorPoint = Vector2.new(0.5, 1)
		buyBtn.Position = UDim2.new(0.5, 0, 1, -10)
		buyBtn.ZIndex = 9
		for _, d in buyBtn:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 10
			end
		end
		oddsBuy = buyBtn
		local need = Theme.bodyText(oddsPanel, Theme.type.label, C.gold)
		need.Name = "NeedMore"
		need.AnchorPoint = Vector2.new(0.5, 1)
		need.Size = UDim2.new(1, -16, 0, 24)
		need.Position = UDim2.new(0.5, 0, 1, -74)
		need.ZIndex = 9
		need.Text = ""
		oddsNeed = need
	end
	-- The panel keeps a margin from the screen edges (PC).
	local function fitOdds()
		local pop = HudLayout.oddsPopup(MODE, gui.AbsoluteSize.Y)
		oddsPanel.Size = UDim2.new(0, if DESKTOP then 560 else 340, pop.heightScale, 0)
		oddsPanel.Position = UDim2.fromScale(0.5, pop.centerScale)
	end
	fitOdds()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitOdds)

	-- The first egg's call to action (design: first 10 seconds). One card, one tap: title, the odds
	-- of THIS egg on a chip, and a big button. Shown whenever the egg is the free rescue egg
	-- (no critters and not enough Glow), so a new player never has to find a menu. The odds are
	-- filled in by render() from the same Economy helpers as the odds chip and panel.
	local eggCard = panel(gui, "FreeEgg", UDim2.fromOffset(340, 176), UDim2.fromOffset(0, 0))
	eggCard.AnchorPoint = Vector2.new(0.5, 0.5)
	eggCard.Visible = false
	eggCard.ZIndex = 5
	local cardRim = eggCard:FindFirstChildOfClass("UIStroke")
	if cardRim then
		cardRim.Color = C.gold
		cardRim.Thickness = Theme.stroke.heavy
	end
	-- A gold ribbon centred on the top edge carries the title (GDD: "Free Egg" ribbon).
	local cardRibbon = Theme.ribbon(eggCard, Strings.eggCardTitle, C.gold)
	cardRibbon.Size = UDim2.new(0.8, 0, 0, 38)
	cardRibbon.ZIndex = 6
	for _, d in cardRibbon:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 7
		end
	end
	local cardOdds, cardOddsText = Theme.chip(eggCard, "Odds", "", C.panelRaised, C.ink)
	cardOdds.AnchorPoint = Vector2.new(0.5, 0)
	cardOdds.Size = UDim2.new(1, -16, 0, 24)
	cardOdds.Position = UDim2.new(0.5, 0, 0, 34)
	cardOdds.ZIndex = 6
	cardOddsText.ZIndex = 7
	local cardButton = Theme.button(eggCard, "Hatch", Strings.eggCardButton, C.gold, UDim2.new(1, -16, 0, 52))
	cardButton.AnchorPoint = Vector2.new(0.5, 1)
	cardButton.Position = UDim2.new(0.5, 0, 1, -8)
	cardButton.ZIndex = 6
	for _, d in cardButton:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 7
		end
	end

	return {
		gui = gui,
		bannerCap = bannerCap,
		eggCard = eggCard,
		eggCardOdds = cardOddsText,
		eggCardButton = cardButton,
		oddsBuy = oddsBuy,
		oddsNeed = oddsNeed,
		isLockShown = function(): boolean
			return lockShown
		end,
		setLockShown = function(show: boolean)
			if show ~= lockShown then
				lockShown = show
				lock.Visible = show
			end
		end,
		glowText = glowText,
		rateText = rateText,
		storage = collectBar :: Theme.Bar,
		buyOrb = buyOrb,
		oddsText = oddsText,
		oddsCompact = function()
			return compactOdds
		end,
		-- True when this plain text fits the chip well at its current size (full tier names).
		oddsFits = function(plain: string): boolean
			local box = oddsText.AbsoluteSize
			if box.X <= 0 or box.Y <= 0 then
				return false
			end
			oddsMeasure.FontFace = oddsText.FontFace
			oddsMeasure.TextSize = oddsText.TextSize
			oddsMeasure.Size = UDim2.fromOffset(box.X, box.Y)
			local rows = 0
			for line in string.gmatch(plain, "[^\n]+") do
				rows += 1
				oddsMeasure.Text = line
				if oddsMeasure.TextBounds.X > box.X - 4 then
					return false
				end
			end
			return rows * (oddsText.TextSize + 2) <= box.Y
		end,
		carry = carry,
		carryText = carryText,
		toast = toast,
		toastText = toastText,
		toastSub = toastSub,
		banner = banner,
		bannerRim = bannerRim,
		bannerTitle = bannerTitle,
		bannerSub = bannerSub,
		timer = timer,
		timerTitle = timerTitle,
		timerClock = timerClock,
		collect = collect,
		collectTitle = collectTitle,
		collectSub = collectSub,
		buy = buy,
		buyTitle = buyTitle,
		buySub = buySub,
		lock = lock,
		lockTitle = lockTitle,
		lockSub = lockSub,
		oddsChip = oddsChip,
		column = column,
		oddsPanel = oddsPanel,
		oddsBody = oddsBody,
		oddsClose = oddsClose,
	}
end

-- My den Model: the one whose OwnerUserId is me. Display only.
local function findMyDen(): Instance?
	local world = workspace:FindFirstChild("World")
	local dens = world and world:FindFirstChild("Dens")
	if not dens then
		return nil
	end
	for _, den in dens:GetChildren() do
		if den:GetAttribute("OwnerUserId") == player.UserId then
			return den
		end
	end
	return nil
end

-- Lockdown state from my den's attributes (server time, D-011): active, then cooldown, then ready.
local function lockdownStatus(): (string, number)
	local den = findMyDen()
	if not den then
		return "ready", 0
	end
	local now = workspace:GetServerTimeNow()
	local activeUntil = den:GetAttribute("LockdownUntil")
	local readyAt = den:GetAttribute("LockdownReadyAt")
	if type(activeUntil) == "number" and now < activeUntil then
		return "active", activeUntil - now
	end
	if type(readyAt) == "number" and now < readyAt then
		return "cooldown", readyAt - now
	end
	return "ready", 0
end

-- Calls `fn(instance)` once the named child of Remotes exists (now or later). The client never
-- creates remotes; the server owns them.
local function whenRemote(name: string, fn: (Instance) -> ())
	local found = remotes:FindFirstChild(name)
	if found then
		fn(found)
		return
	end
	local conn: RBXScriptConnection
	conn = remotes.ChildAdded:Connect(function(child)
		if child.Name == name then
			conn:Disconnect()
			fn(child)
		end
	end)
end

local function request(name: string, busy: { [string]: boolean }, onResult: ((any) -> ())?)
	local remote = remotes:FindFirstChild(name)
	if not remote or not remote:IsA("RemoteFunction") or busy[name] then
		return
	end
	busy[name] = true
	task.spawn(function()
		local ok, result = pcall(function()
			return remote:InvokeServer()
		end)
		busy[name] = false
		if ok and onResult then
			onResult(result)
		end
	end)
end

function HudController.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	local ui = build()
	local busy: { [string]: boolean } = {}

	-- Glow gained (GDD "Reward moments"): the counter counts up and pops, a "+N" rises from the
	-- Collect button and a few orbs fly to the counter. Display only; `banked` is what the server
	-- answered. Under Reduce Motion: the number jumps and a still "+N" shows for 1 s.
	local fxLayer = Instance.new("Frame")
	fxLayer.Name = "FxLayer"
	fxLayer.BackgroundTransparency = 1
	fxLayer.Size = UDim2.fromScale(1, 1)
	fxLayer.Active = false
	fxLayer.ZIndex = 20
	fxLayer.Parent = ui.gui
	local countUntil = 0
	local countRateUntil = 0
	local lastRate: number? = nil
	local function layerScale(button: GuiObject, dx: number): Vector2
		local size = fxLayer.AbsoluteSize
		local centre = button.AbsolutePosition + button.AbsoluteSize / 2 - fxLayer.AbsolutePosition
		return Vector2.new((centre.X + dx) / math.max(size.X, 1), centre.Y / math.max(size.Y, 1))
	end
	local function playGlowGain(banked: number, before: number)
		if banked < 1 then
			return
		end
		local from = layerScale(ui.collect, 0)
		local pill = ui.glowText.Parent :: GuiObject
		local to = layerScale(pill, -pill.AbsoluteSize.X / 2 + 20)
		countUntil = os.clock() + 0.9
		Fx.countUp(ui.glowText, before, before + banked, HudMath.abbreviate, if banked > 1000 then 0.8 else 0.5)
		-- Beside the button column (left of it), never over a button label.
		Fx.floatText(fxLayer, Vector2.new(from.X - 0.2, from.Y), "+" .. HudMath.abbreviate(banked), Color3.new(1, 1, 1))
		if Theme.reducedMotion() then
			return
		end
		Fx.pop(pill)
		for i = 1, math.clamp(math.ceil(math.log10(banked + 1)) + 2, 3, 6) do
			task.delay((i - 1) * 0.04, function()
				local orb = Theme.orb(fxLayer, 18)
				orb.AnchorPoint = Vector2.new(0.5, 0.5)
				orb.Size = UDim2.fromScale(0.03, 0.03)
				local ar = Instance.new("UIAspectRatioConstraint")
				ar.AspectRatio = 1
				ar.Parent = orb
				orb.Position = UDim2.fromScale(from.X, from.Y)
				local tween = TweenService:Create(
					orb,
					TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.fromScale(to.X, to.Y) }
				)
				tween.Completed:Once(function()
					orb:Destroy()
				end)
				tween:Play()
			end)
		end
	end
	local function doCollect()
		local before = DenController.getState() :: any
		local glowBefore = if before then before.glow else 0
		request(Net.Requests.Collect, busy, function(result)
			if type(result) == "number" then
				playGlowGain(result, glowBefore)
			end
		end)
	end
	ui.collect.Activated:Connect(doCollect)
	local playToken = 0 -- bumps to cancel a hatch reveal that is still playing
	local showHatch: (critter: any) -> () = function() end
	local function buyEgg(after: (() -> ())?)
		request(Net.Requests.BuyEgg, busy, function(result)
			if after then
				after()
			end
			showHatch(result)
		end)
	end
	ui.oddsChip.Activated:Connect(function()
		ui.oddsPanel.Visible = not ui.oddsPanel.Visible
	end)
	-- One tap on the free-egg card asks the server for the egg; the card never decides anything.
	ui.eggCardButton.Activated:Connect(function()
		buyEgg(nil)
	end)
	if ui.oddsBuy then
		ui.oddsBuy.Activated:Connect(function()
			buyEgg(function()
				ui.oddsPanel.Visible = false
			end)
		end)
	end
	ui.oddsClose.Activated:Connect(function()
		ui.oddsPanel.Visible = false
	end)
	local toastToken = 0
	-- kind picks the text colour: "gold" (default), "go", "lock" or "plain".
	local function showToast(text: string, sub: string?, kind: string?)
		toastToken += 1
		local token = toastToken
		ui.toastText.Text = text
		ui.toastText.TextColor3 = if kind == "go"
			then C.go
			elseif kind == "lock" then C.lock
			elseif kind == "plain" then C.ink
			else C.gold
		-- A second short line grows the toast; the main line keeps the top 40 px.
		ui.toastSub.Text = sub or ""
		ui.toastSub.Visible = sub ~= nil
		ui.toast.Size = UDim2.fromOffset(ui.toast.Size.X.Offset, if sub then 62 else 40)
		ui.toastText.Size = UDim2.new(1, -16, 0, 40)
		ui.toast.Visible = true
		task.delay(TOAST_SECONDS, function()
			if token == toastToken then
				ui.toast.Visible = false
			end
		end)
	end

	local buyShort = 0 -- Glow missing for the paid egg, set by render (display only)
	local function doBuy()
		if buyShort > 0 then
			-- Too little Glow: say why on the spot. The server still decides (and also pushes EggRefused).
			showToast(Strings.format(Strings.shopNeedGlow, { n = HudMath.abbreviate(buyShort) }), nil, "lock")
			return
		end
		buyEgg(nil)
	end
	ui.buy.Activated:Connect(doBuy)
	PadNav.register(ui.oddsPanel, nil, true)
	PadNav.register(ui.eggCard, function() end) -- the free-egg card stays up until the egg is hatched
	whenRemote(Net.Pushes.EggRefused, function(remote)
		if not remote:IsA("RemoteEvent") then
			return
		end
		remote.OnClientEvent:Connect(function(reason: any)
			if type(reason) == "string" and reason ~= "" then
				showToast(reason, nil, "lock")
			end
		end)
	end)

	-- Hatch moment (GDD "Hatch reveal"). Shown from the server's answer only; it never decides
	-- anything. Wobbling egg, white flash, critter pop with a burst, name in the reward font, tier
	-- ribbon, rate chip, the odds line, then "Nice!". Tapping the scrim skips to the end state.
	do
		local hatchGui = Ui.screenGui("HatchPopup", 9, player:WaitForChild("PlayerGui"))
		local scrim = Theme.scrim(hatchGui, "Scrim")
		scrim.Visible = false
		scrim.Active = true
		local pop = Theme.panel(scrim, "Popup", UDim2.fromScale(0.5, 0.86), UDim2.fromScale(0.5, 0.5))
		pop.AnchorPoint = Vector2.new(0.5, 0.5)
		local cap = Instance.new("UISizeConstraint")
		cap.MaxSize = Vector2.new(480, 620)
		cap.Parent = pop
		local ribbon, ribbonText = Theme.ribbon(pop, "", C.gold)
		ribbon.Size = UDim2.fromScale(0.6, 0.13)
		local ribbonGradient = ribbon:FindFirstChildOfClass("UIGradient") :: UIGradient

		local stage = Instance.new("Frame")
		stage.Name = "Stage"
		stage.AnchorPoint = Vector2.new(0.5, 0.5)
		stage.Position = UDim2.fromScale(0.5, 0.235)
		stage.Size = UDim2.fromScale(0.5, 0.27)
		stage.BackgroundTransparency = 1
		stage.Active = false
		local stageAspect = Instance.new("UIAspectRatioConstraint")
		stageAspect.AspectRatio = 1
		stageAspect.DominantAxis = Enum.DominantAxis.Height
		stageAspect.Parent = stage
		stage.Parent = pop

		-- The egg: a tall gold oval with spots and a shine that takes the tier colour at the end.
		local eggHolder = Instance.new("Frame")
		eggHolder.Name = "EggHolder"
		eggHolder.BackgroundTransparency = 1
		eggHolder.Size = UDim2.fromScale(1, 1)
		eggHolder.Active = false
		eggHolder.ZIndex = 3
		eggHolder.Parent = stage
		local egg = Instance.new("Frame")
		egg.Name = "Egg"
		egg.AnchorPoint = Vector2.new(0.5, 0.5)
		egg.Position = UDim2.fromScale(0.5, 0.5)
		egg.Size = UDim2.fromScale(0.76, 1)
		egg.BorderSizePixel = 0
		egg.ZIndex = 3
		Theme.scaleCorner(egg, 0.5)
		Theme.border(egg, "card")
		Theme.gradient(egg, "gold")
		egg.Parent = eggHolder
		for i, spot in { { 0.3, 0.55, 0.16 }, { 0.62, 0.42, 0.12 }, { 0.55, 0.72, 0.14 } } :: { { number } } do
			local dot = Instance.new("Frame")
			dot.Name = "Spot" .. i
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(spot[1], spot[2])
			dot.Size = UDim2.fromScale(spot[3], spot[3] * 0.76)
			dot.BackgroundColor3 = Color3.fromHex("B87608")
			dot.BackgroundTransparency = 0.35
			dot.BorderSizePixel = 0
			dot.ZIndex = 4
			Theme.scaleCorner(dot, 0.5)
			dot.Parent = egg
		end
		local eggShine = Instance.new("Frame")
		eggShine.Name = "Shine"
		eggShine.Position = UDim2.fromScale(0.2, 0.1)
		eggShine.Size = UDim2.fromScale(0.2, 0.3)
		eggShine.BackgroundColor3 = Color3.new(1, 1, 1)
		eggShine.BackgroundTransparency = 0.25
		eggShine.BorderSizePixel = 0
		eggShine.Rotation = 20
		eggShine.ZIndex = 4
		Theme.scaleCorner(eggShine, 0.5)
		eggShine.Parent = egg

		-- The critter: a disc in the tier colour (placeholder until F20 models land).
		local blob = Instance.new("Frame")
		blob.Name = "Critter"
		blob.AnchorPoint = Vector2.new(0.5, 0.5)
		blob.Position = UDim2.fromScale(0.5, 0.5)
		blob.Size = UDim2.fromScale(0.95, 0.95)
		blob.BorderSizePixel = 0
		blob.ZIndex = 3
		blob.Visible = false
		Theme.scaleCorner(blob, 0.5)
		Theme.border(blob, "panel")
		Theme.gradient(blob, 0.2)
		local blobScale = Instance.new("UIScale")
		blobScale.Parent = blob
		blob.Parent = stage
		-- Primitive critter face (ears, eyes, nose) on the tier-coloured body; no image asset.
		local function part(name: string, pos: UDim2, size: UDim2, color: Color3, z: number)
			local f = Instance.new("Frame")
			f.Name = name
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = pos
			f.Size = size
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.ZIndex = z
			f.Active = false
			Theme.scaleCorner(f, 0.5)
			f.Parent = blob
			return f
		end
		part("EarL", UDim2.fromScale(0.22, 0.1), UDim2.fromScale(0.26, 0.26), Color3.new(1, 1, 1), 2)
		part("EarR", UDim2.fromScale(0.78, 0.1), UDim2.fromScale(0.26, 0.26), Color3.new(1, 1, 1), 2)
		part("EyeL", UDim2.fromScale(0.36, 0.45), UDim2.fromScale(0.13, 0.13), C.ink, 5)
		part("EyeR", UDim2.fromScale(0.64, 0.45), UDim2.fromScale(0.13, 0.13), C.ink, 5)
		part("Nose", UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.1, 0.07), C.ink, 5)

		local title = Theme.text(pop, Theme.type.hero, C.ink)
		title.Name = "Name"
		title.Font = Theme.reward
		Theme.textStroke(title, 4)
		title.Position = UDim2.fromScale(0.05, 0.445)
		title.Size = UDim2.fromScale(0.9, 0.12)
		local rate = Theme.chip(pop, "Rate", "", C.panelRaised, C.ink)
		rate.AnchorPoint = Vector2.new(0.5, 0)
		rate.Position = UDim2.fromScale(0.5, 0.57)
		rate.Size = UDim2.fromScale(0.74, 0.08)
		local rateLabel = rate:FindFirstChild("Text") :: TextLabel
		rateLabel.Size = UDim2.new(0.8, 0, 1, -4)
		rateLabel.Position = UDim2.new(0.2, 0, 0, 2)
		local rateOrb = Theme.orb(rate, 18)
		rateOrb.AnchorPoint = Vector2.new(0.5, 0.5)
		rateOrb.Position = UDim2.fromScale(0.12, 0.5)
		rateOrb.Size = UDim2.fromScale(0.7, 0.7)
		local orbAspect = Instance.new("UIAspectRatioConstraint")
		orbAspect.AspectRatio = 1
		orbAspect.DominantAxis = Enum.DominantAxis.Height
		orbAspect.Parent = rateOrb
		-- The odds of THIS roll stay on screen after it (every roll shows its odds).
		-- The rolled look (mutation) from the server's critter: "Shiny!" in its colour, or "No bonus look".
		local lookChip, lookText = Theme.chip(pop, "Look", "", C.panelSunken, C.ink)
		lookChip.AnchorPoint = Vector2.new(0.5, 0.5)
		lookChip.Position = UDim2.fromScale(0.5, 0.405)
		lookChip.Size = UDim2.fromScale(0.6, 0.06)
		lookChip.ZIndex = 6
		lookChip.Visible = false
		lookText.ZIndex = 7
		local oddsLine = Theme.bodyText(pop, Theme.type.caption, C.inkDim)
		oddsLine.Name = "OddsLine"
		oddsLine.Position = UDim2.fromScale(0.05, 0.655)
		oddsLine.Size = UDim2.fromScale(0.9, 0.11)
		oddsLine.TextWrapped = true
		local nice = Theme.button(pop, "Place", Strings.hatchPlace, C.go, UDim2.fromScale(0.6, 0.18))
		nice.AnchorPoint = Vector2.new(0.5, 0)
		nice.Position = UDim2.fromScale(0.5, 0.78)
		nice.Activated:Connect(function()
			playToken += 1
			scrim.Visible = false
		end)

		local skipped = false
		-- PC: Enter presses Nice! (not Space, which jumps; Esc is Roblox's menu).
		ContextActionService:BindAction("RaidNight_HatchEnter", function(_, state)
			if state == Enum.UserInputState.Begin and scrim.Visible and nice.Visible then
				playToken += 1
				scrim.Visible = false
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter)
		-- Pad: A presses Nice!, B skips the reveal first, then closes it like Nice!.
		PadNav.register(scrim, function()
			if nice.Visible then
				playToken += 1
				scrim.Visible = false
			else
				skipped = true
			end
		end)
		scrim.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				skipped = true
			end
		end)

		local TIER_RANK: { [string]: number } =
			{ Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7 }
		local WOBBLE_SECONDS = {
			Common = 0.6,
			Uncommon = 0.6,
			Rare = 0.9,
			Epic = 0.9,
		}
		-- The hatched species' real model (F20), when the server has sent its template; else the face art.
		local modelHandle: CritterViewport.Handle? = nil
		local modelScale: UIScale? = nil
		local function setHidden(shown: boolean)
			-- Reveal-state parts: shown after the egg cracks.
			blob.Visible = shown and modelHandle == nil
			if modelHandle then
				modelHandle.container.Visible = shown
			end
			title.Visible = shown
			rate.Visible = shown
			oddsLine.Visible = shown
			lookChip.Visible = shown and lookText.Text ~= ""
			ribbon.Visible = shown
			eggHolder.Visible = not shown
		end

		HatchBus.connect(function(critter)
			showHatch(critter)
		end)
		showHatch = function(critter)
			local species = if type(critter) == "table" then CritterCatalog.get(critter.speciesId) else nil
			if not species then
				return
			end
			ui.oddsPanel.Visible = false -- the reveal never opens over the odds panel
			playToken += 1
			local mine = playToken
			skipped = false
			local color = C.tier[species.tier] or C.tier.Common
			local rar = Theme.rarity[species.tier]
			-- Body gradient in the tier colour; ears use the tier's light colour. Common's grey is
			-- darkened a little so the white outline and ears still read against the popup.
			blob.BackgroundColor3 = Color3.new(1, 1, 1)
			for _, g in blob:GetChildren() do
				if g:IsA("UIGradient") and rar then
					g.Color = ColorSequence.new(rar.top, rar.bottom)
				end
			end
			for _, ear in { blob:FindFirstChild("EarL"), blob:FindFirstChild("EarR") } do
				(ear :: Frame).BackgroundColor3 = (rar or Theme.rarity.Common).bottom
			end
			if rar then
				ribbonGradient.Color = ColorSequence.new(rar.top, rar.bottom)
			end
			ribbonText.Text = Theme.upper(species.tier)
			title.Text = species.name
			rateLabel.Text = Strings.format(Strings.hatchRateFull, { rate = tostring(species.glowPerSecond) })
			-- Odds line: the free egg is always Common; otherwise the tier's share of this egg.
			local line = Strings.oddsSub
			if type(critter) == "table" and critter.untradeable == true then
				line = Strings.freeEggRibbon
			else
				local tiers, labels = nextOdds(false)
				for i, t in tiers do
					if t.tier == species.tier then
						line = Strings.format(Strings.hatchOdds, { tier = species.tier, pct = labels[i] })
					end
				end
			end
			oddsLine.Text = line
			local look = if type(critter) == "table" and type(critter.mutation) == "string"
				then critter.mutation
				else nil
			if look == nil then
				lookText.Text = ""
			elseif look == "None" then
				lookText.Text = Strings.hatchNoLook
				lookChip.BackgroundColor3 = C.panelSunken
				lookText.TextColor3 = C.inkDim
			else
				local gain = Economy.mutationMultiplier(look :: any)
				lookText.Text = Strings.format(Strings.hatchLook, { look = Strings.eventMutNames[look] or look })
					.. (if gain > 1 then "  " .. Strings.format(Strings.hatchLookGlow, { n = tostring(gain) }) else "")
				if type(critter) == "table" and type(critter.lookChance) == "string" then
					line ..= "\n" .. Strings.format(Strings.hatchLookOdds, {
						look = Strings.eventMutNames[look] or look,
						pct = critter.lookChance,
					})
				end
				oddsLine.Text = line
				lookChip.BackgroundColor3 = Theme.mutationColor(look)
				lookText.TextColor3 = C.ink
			end
			eggShine.BackgroundColor3 = Color3.new(1, 1, 1)
			eggHolder.Rotation = 0
			blobScale.Scale = 1
			if modelHandle then
				modelHandle.destroy()
				modelHandle = nil
				modelScale = nil
			end
			if type(critter) == "table" and CritterViewport.has(critter.speciesId) then
				local h = CritterViewport.mount(stage, critter.speciesId, { spin = true })
				h.container.Name = "CritterModel"
				h.container.ZIndex = 3
				h.container.AnchorPoint = Vector2.new(0.5, 0.5) -- the model gets more room than the face art had
				h.container.Position = UDim2.fromScale(0.5, 0.5)
				h.container.Size = UDim2.fromScale(1.3, 1.3)
				h.container.Visible = false
				modelScale = Instance.new("UIScale");
				(modelScale :: UIScale).Parent = h.container
				modelHandle = h
			end
			nice.Visible = false
			setHidden(false)
			scrim.BackgroundTransparency = 1
			scrim.Visible = true
			Ui.pop(pop)
			Theme.tween(scrim, TweenInfo.new(0.15), { BackgroundTransparency = Theme.scrimTransparency })
			task.spawn(function()
				local function waitFor(seconds: number)
					local elapsed = 0
					while elapsed < seconds and not skipped and playToken == mine do
						elapsed += task.wait(0.03)
					end
				end
				local reduced = Theme.reducedMotion()
				if not reduced then
					local swings = math.max(2, math.floor((WOBBLE_SECONDS[species.tier] or 1.3) / 0.12))
					for i = 1, swings do
						if skipped or playToken ~= mine then
							break
						end
						if i == swings then
							eggShine.BackgroundColor3 = color
						end
						local dir = if i % 2 == 1 then 8 else -8
						TweenService:Create(eggHolder, TweenInfo.new(0.12, Enum.EasingStyle.Sine), { Rotation = dir })
							:Play()
						waitFor(0.12)
					end
				end
				if playToken ~= mine then
					return
				end
				-- Reveal.
				eggHolder.Rotation = 0
				setHidden(true)
				local stopRays: (() -> ())? = nil
				if not skipped and not reduced then
					Fx.flash(pop, Vector2.new(0.5, 0.235), 1.2)
					blobScale.Scale = 0.6
					TweenService:Create(
						blobScale,
						TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Scale = 1 }
					):Play()
					if modelScale then
						modelScale.Scale = 0.6
						TweenService:Create(
							modelScale,
							TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Scale = 1 }
						):Play()
					end
					local rank = TIER_RANK[species.tier] or 1
					if rank >= 3 then
						local pieces = if rank >= 5 then 24 else 12
						Fx.burst(pop, Vector2.new(0.5, 0.235), { color, Color3.new(1, 1, 1), C.gold }, pieces, 0.32)
					end
					if rank >= 5 then
						stopRays = Fx.rays(stage, Vector2.new(0.5, 0.5), color, 2.4)
					end
					waitFor(0.4)
				end
				if playToken ~= mine then
					if stopRays then
						stopRays()
					end
					return
				end
				nice.Visible = true
				if stopRays then
					-- Rays keep turning until the popup closes.
					local closer: RBXScriptConnection? = nil
					closer = scrim:GetPropertyChangedSignal("Visible"):Connect(function()
						if not scrim.Visible then
							(stopRays :: () -> ())()
							if closer then
								closer:Disconnect()
							end
						end
					end)
				end
			end)
		end
	end

	-- Breach banner. It pulses its rim unless Reduced motion is on; the pulse stops when it hides.
	local bannerToken = 0
	local pulse: Tween? = nil
	local function showBanner(title: string)
		bannerToken += 1
		local token = bannerToken
		ui.bannerTitle.Text = title
		ui.bannerSub.Text = if DESKTOP then Strings.breachSubDesktop else Strings.breachSub
		ui.banner.Visible = true
		if pulse then
			pulse:Cancel()
			pulse = nil
		end
		ui.bannerRim.Color = C.night900
		if not Theme.reducedMotion() then
			local t = TweenService:Create(
				ui.bannerRim,
				TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Color = C.revenge }
			)
			pulse = t
			t:Play()
		end
		task.delay(BANNER_SECONDS, function()
			if token == bannerToken then
				ui.banner.Visible = false
				if pulse then
					pulse:Cancel()
					pulse = nil
				end
			end
		end)
	end

	-- No optimistic state: the result only picks a toast; the button follows the den attributes.
	ui.lock.Activated:Connect(function()
		request(LOCKDOWN_REMOTE, busy, function(result)
			showToast(
				if result == true then Strings.lockdownStarted else Strings.lockdownRefused,
				nil,
				if result == true then "lock" else nil
			)
		end)
	end)

	-- PC key shortcuts 1-5 and Q (no on-screen hotbar since F24: the left stack and the action
	-- column are the buttons). Keys go through ContextActionService and Pass, so nothing that
	-- already listens for 1-6 or Q is swallowed. Only bound with a keyboard and no touch.
	-- Opening the egg odds panel replaces any open menu screen (the event panel included).
	ui.oddsPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if ui.oddsPanel.Visible then
			(require(script.Parent:WaitForChild("MenuController")) :: any).close()
		end
	end)
	local function openScreen(id: string)
		local menu = script.Parent:WaitForChild("MenuController") :: ModuleScript
		(require(menu) :: any).toggle(id)
	end
	local ACTIONS: { [string]: () -> () } = {
		eggs = function()
			ui.oddsPanel.Visible = not ui.oddsPanel.Visible
		end,
		raid = function()
			(require(script.Parent:WaitForChild("RaidPortalController")) :: any).toggle()
		end,
		shop = function()
			openScreen("Shop")
		end,
		critters = function()
			openScreen("Bag")
		end,
		defenses = function()
			openScreen("Den")
		end,
		lockdown = function()
			if not OnboardingController.isComplete() then
				return -- hidden until onboarding is complete; the server would answer anyway
			end
			request(LOCKDOWN_REMOTE, busy, function(result)
				showToast(
					if result == true then Strings.lockdownStarted else Strings.lockdownRefused,
					nil,
					if result == true then "lock" else nil
				)
			end)
		end,
	}
	-- Key caps on the buttons (PC only; Theme.keyBadge returns nil elsewhere).
	Theme.keyBadge(ui.collect, HudLayout.KEYS.collect)
	Theme.keyBadge(ui.buy, HudLayout.KEYS.buyEgg)
	Theme.keyBadge(ui.oddsChip, HudLayout.SLOTS[1].keyLabel)
	Theme.keyBadge(ui.lock, HudLayout.SLOTS[6].keyLabel)
	-- R Collect and G Buy Egg (PC); gamepad: L1 Collect, Y Buy Egg, R1 Raid portal, D-pad Left puts the
	-- selection on the menu stack (A opens a screen, B closes it). Collect and Buy Egg only send the same
	-- requests as their buttons; the server decides. Ignored while a panel is open or the raid HUD is up.
	local function whenFree(fn: () -> (), button: GuiObject)
		return function(_: string, state: Enum.UserInputState)
			if state == Enum.UserInputState.Begin and button.Visible and not PadNav.anyOpen() then
				fn()
			end
			return Enum.ContextActionResult.Pass
		end
	end
	if DESKTOP then
		ContextActionService:BindAction(
			"RaidNight_collect",
			whenFree(doCollect, ui.collect),
			false,
			Enum.KeyCode[HudLayout.KEYS.collect]
		)
		ContextActionService:BindAction(
			"RaidNight_buyEgg",
			whenFree(doBuy, ui.buy),
			false,
			Enum.KeyCode[HudLayout.KEYS.buyEgg]
		)
	end
	ContextActionService:BindAction(
		"RaidNight_PadCollect",
		whenFree(doCollect, ui.collect),
		false,
		Enum.KeyCode[HudLayout.PAD.collect]
	)
	ContextActionService:BindAction(
		"RaidNight_PadBuyEgg",
		whenFree(doBuy, ui.buy),
		false,
		Enum.KeyCode[HudLayout.PAD.buyEgg]
	)
	ContextActionService:BindAction("RaidNight_PadRaid", function(_, state)
		if state == Enum.UserInputState.Begin and not PadNav.anyOpen() then
			ACTIONS.raid()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode[HudLayout.PAD.raid])
	ContextActionService:BindAction("RaidNight_PadMenu", function(_, state)
		if state == Enum.UserInputState.Begin and not PadNav.anyOpen() then
			local menu = require(script.Parent:WaitForChild("MenuController")) :: any
			local first = menu.firstButton()
			if first and first.Visible then
				GuiService.SelectedObject = first
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode[HudLayout.PAD.menu])
	if DESKTOP then
		for _, slot in HudLayout.SLOTS do
			local action = ACTIONS[slot.action]
			ContextActionService:BindAction("RaidNight_" .. slot.action, function(_, state)
				if state == Enum.UserInputState.Begin then
					action()
				end
				return Enum.ContextActionResult.Pass
			end, false, Enum.KeyCode[slot.keyName])
		end
	end

	whenRemote(Net.Pushes.BeingRaidedLive, function(remote)
		if not remote:IsA("RemoteEvent") then
			return
		end
		remote.OnClientEvent:Connect(function(raiderUserId: any)
			local name: string? = nil
			if type(raiderUserId) == "number" then
				local found = Players:GetPlayerByUserId(raiderUserId)
				name = if found then found.DisplayName else nil
			end
			showBanner(
				if name then Strings.format(Strings.beingRaided, { name = name }) else Strings.beingRaidedUnknown
			)
		end)
	end)

	-- Live steal outcome for the raider. Display only: the server already decided (D-020).
	whenRemote(Net.Pushes.RaidEnded, function(remote)
		if not remote:IsA("RemoteEvent") then
			return
		end
		remote.OnClientEvent:Connect(function(payload: any)
			-- Async raids carry a reason; RaidHudController shows their outcome card instead.
			if type(payload) ~= "table" or payload.reason ~= nil then
				return
			end
			local speciesId = payload.speciesId
			local species = if type(speciesId) == "string" then CritterCatalog.get(speciesId) else nil
			local name = if species then species.name else "?"
			if payload.raidId == "" then
				showToast(Strings.format(Strings.dropped, { name = name }), nil, "plain")
			elseif payload.escaped == true then
				showToast(Strings.format(Strings.stolen, { name = name }), nil, "go")
			else
				showToast(Strings.stealUnconfirmed, Strings.stealUnconfirmedSub)
			end
		end)
	end)

	local lockHinted = false
	local function render()
		local state, receivedAt = DenController.getState()
		local showCard = false
		if state then
			local elapsed = os.clock() - receivedAt
			local stored = HudMath.predictStored(state.stored, state.storageCap, state.ratePerSecond, elapsed)
			-- One source for the shown price: what the server published (EggPrice). 0 = free rescue egg.
			-- nil until the first push, then the button shows no number.
			local shownPrice = OnboardingController.eggPrice()
			local price = shownPrice or 0
			local free = shownPrice == 0

			if os.clock() >= countUntil then
				ui.glowText.Text = HudMath.abbreviate(state.glow)
			end
			local share = if state.storageCap > 0 then math.clamp(stored / state.storageCap, 0, 1) else 0
			local full = HudLayout.storageTone(share) == "full"
			ui.storage.set(share, full)
			local rateFormat = function(n: number): string
				return Strings.format(Strings.ratePerSecond, { rate = HudMath.abbreviate(n) })
			end
			if full then
				ui.rateText.Text = Strings.ratePaused
			elseif os.clock() >= countRateUntil then
				ui.rateText.Text = rateFormat(state.ratePerSecond)
			end
			if lastRate and state.ratePerSecond > lastRate and not full then
				countRateUntil = os.clock() + 0.6
				Fx.countUp(ui.rateText, lastRate, state.ratePerSecond, rateFormat, 0.5)
			end
			lastRate = state.ratePerSecond
			ui.rateText.TextColor3 = if full then C.inkMute else C.glowText

			-- The Collect button carries the jar: "N waiting" (Glow not banked yet; the pill shows the
			-- banked total) with a fill bar; gold and "Full" when the jar is full.
			local collectColor = if full then COLOR.collectFull else COLOR.collect
			ui.collectTitle.Text = Strings.collect
			ui.collectSub.Text = if full
				then Strings.storageFull
				else Strings.format(Strings.collectWaiting, { n = HudMath.abbreviate(stored) })
			setEnabled(ui.collect, stored >= 1, collectColor)

			ui.buyTitle.Text = Strings.buyEgg
			local egg = ShopMath.egg(state.glow, price, free)
			local needMore = shownPrice ~= nil and egg.label == "need"
			local deal = shownPrice ~= nil and not needMore and OnboardingController.starterDeal()
			ui.buySub.Text = if free
				then Strings.free
				elseif needMore then Strings.format(Strings.buyNeed, { n = HudMath.abbreviate(egg.missing) })
				elseif shownPrice and deal then Strings.format(Strings.buyDeal, { n = HudMath.abbreviate(price) })
				elseif shownPrice then HudMath.abbreviate(price) .. " " .. Strings.glow
				else ""
			ui.buyOrb.Visible = not free and shownPrice ~= nil and not needMore and not deal
			-- The price starts after the orb (orb 16 px + 4 px gap) so the icon never covers a digit.
			local priceShift = if ui.buyOrb.Visible then 20 else 0
			ui.buySub.Position = UDim2.new(0.3, priceShift, 0.42, 0)
			ui.buySub.Size = UDim2.new(0.68, -4 - priceShift, 0.38, 0)
			setEnabled(ui.buy, shownPrice ~= nil and egg.enabled, COLOR.buy)
			-- Greyed but still tappable: a tap with too little Glow explains itself (toast below).
			buyShort = if needMore then egg.missing else 0
			ui.buy.Active = shownPrice ~= nil

			-- Egg odds for THIS egg: compact tier lines always visible, species in the panel.
			if ui.oddsBuy then
				local title = ui.oddsBuy:FindFirstChild("Title") :: TextLabel
				title.Text = if free
					then Strings.shopBuyFree
					else Strings.format(Strings.shopBuyFor, { price = HudMath.abbreviate(price) })
				setEnabled(ui.oddsBuy, shownPrice ~= nil and egg.enabled, COLOR.buy)
				if ui.oddsNeed then
					ui.oddsNeed.Text = if egg.label == "need"
						then Strings.format(Strings.shopNeedGlow, { n = HudMath.abbreviate(egg.missing) })
						else ""
				end
			end
			local tiers, labels = nextOdds(free)
			-- Full tier names (child words) in two columns when they fit the well, else short names.
			local isCompact = ui.oddsCompact()
			local function colorOf(tier: string): Color3?
				return C.tier[tier] or C.ink
			end
			local chipText = ""
			if isCompact then
				local fullRows = HudMath.chipRows(OddsText.parts(tiers, labels, false, nil), 2)
				local short = not ui.oddsFits(fullRows)
				chipText = HudMath.chipRows(OddsText.parts(tiers, labels, short, colorOf), 2)
			else
				chipText = table.concat(OddsText.parts(tiers, labels, false, colorOf), "\n")
			end
			if chipText ~= ui.oddsChipText then
				ui.oddsChipText = chipText
				ui.oddsText.Text = chipText
				fillOdds(ui.oddsBody, tiers, labels, free)
			end

			-- The free egg card: only for the rescue egg, the first thing a new player sees.
			showCard = free and #state.critters == 0
			if showCard then
				local parts = {}
				for i, t in tiers do
					table.insert(parts, `{t.tier} {labels[i]}`)
				end
				ui.eggCardOdds.Text = Strings.format(Strings.eggCardOdds, { odds = table.concat(parts, "  ") })
			end
		end
		-- During a raid the Odds, Buy Egg, Collect and Lockdown controls are not useful and crowd the
		-- Grab chip: hide them (the Grab chip lives in the same column and stays).
		local inRaid = player:GetAttribute("RaidHudActive") == true
		for _, child in ui.column:GetChildren() do
			if child:IsA("GuiObject") and child.Name ~= "Steal" then
				if inRaid then
					child.Visible = false
				elseif child.Name == "Lockdown" then
					child.Visible = ui.isLockShown()
				else
					child.Visible = true
				end
			end
		end
		if inRaid then
			ui.oddsPanel.Visible = false
		end
		ui.eggCard.Visible = showCard and not ui.oddsPanel.Visible and not inRaid
		OnboardingController.setBlocked("egg", ui.eggCard.Visible)
		OnboardingController.setBlocked("odds", ui.oddsPanel.Visible)

		-- Top-band layout: everything centres in the free strip between the Glow panel and the
		-- action column (HudLayout.topBand) and stacks under the hint banner when it is up.
		local band = HudLayout.topBand(MODE, ui.gui.AbsoluteSize.X)
		local card = HudLayout.eggCard(band, ui.gui.AbsoluteSize.Y)
		ui.eggCard.Size = UDim2.fromOffset(card.width, card.height)
		ui.eggCard.Position = UDim2.fromOffset(band.center, card.centerY)

		-- Carried critter: display-only Player attribute; "" or absent = not carrying.
		local hintBottom = OnboardingController.bannerBottom()
		local base = if hintBottom > 0 then hintBottom + 6 else 8
		local speciesId = player:GetAttribute("CarryingSpecies")
		local species = if type(speciesId) == "string" and speciesId ~= "" then CritterCatalog.get(speciesId) else nil
		-- The raid HUD shows what you carry during a raid; this pill would sit on top of it.
		ui.carry.Visible = species ~= nil and player:GetAttribute("RaidHudActive") ~= true
		if species then
			ui.carryText.Text = Strings.format(Strings.carrying, { name = species.name, tier = species.tier })
			ui.carryText.TextColor3 = C.tier[species.tier] or C.ink
		end

		-- Lockdown button (rail on phone, Q slot on PC); hidden until onboarding is complete.
		local lockWanted = OnboardingController.isComplete()
		ui.setLockShown(lockWanted)
		local available = remotes:FindFirstChild(LOCKDOWN_REMOTE) ~= nil
		local status, left = lockdownStatus()
		ui.lockTitle.Text = Strings.lockdown
		if not available then
			ui.lockSub.Text = ""
			setEnabled(ui.lock, false, COLOR.lock)
		elseif status == "active" then
			ui.lockSub.Text = Strings.format(Strings.lockdownActive, { time = HudMath.clock(left) })
			setEnabled(ui.lock, false, COLOR.lock)
		elseif status == "cooldown" then
			ui.lockSub.Text = Strings.format(Strings.lockdownCooldown, { time = HudMath.clock(left) })
			setEnabled(ui.lock, false, COLOR.lock)
		else
			ui.lockSub.Text = Strings.lockdownSub
			setEnabled(ui.lock, true, COLOR.lock)
			-- First time it shows: one plain line saying what it does (never again).
			if lockWanted and not lockHinted then
				lockHinted = true
				showToast(Strings.lockdownHintTitle, Strings.lockdownHint, "lock")
			end
		end
		-- Lockdown timer pill; the toast slides below it so neither covers the other.
		local sealed = status == "active"
		ui.timer.Visible = sealed
		local stack = HudLayout.topStack(base, ui.carry.Visible, sealed)
		ui.carry.Size = UDim2.fromOffset(math.min(220, band.width), 40)
		ui.carry.Position = UDim2.fromOffset(band.center, stack.carryY)
		ui.timer.Size = UDim2.fromOffset(math.min(250, band.width), 40)
		ui.timer.Position = UDim2.fromOffset(band.center, stack.timerY)
		ui.toast.Size = UDim2.fromOffset(math.min(280, band.width), ui.toast.Size.Y.Offset)
		ui.toast.Position = UDim2.fromOffset(band.center, stack.toastY)
		ui.banner.Position = UDim2.fromOffset(band.center, base)
		ui.bannerCap.MaxSize = Vector2.new(math.min(if DESKTOP then 560 else 430, band.width), 64)
		if sealed then
			ui.timerTitle.Text = Strings.lockdownStarted
			ui.timerClock.Text = HudMath.clock(left)
		end
	end

	-- Re-render when the server changes the attributes we draw, not only on the timer.
	local watched: { [Instance]: boolean } = {}
	local function watchDen(den: Instance)
		if watched[den] then
			return
		end
		watched[den] = true
		for _, attr in { "OwnerUserId", "LockdownUntil", "LockdownReadyAt" } do
			den:GetAttributeChangedSignal(attr):Connect(render)
		end
	end
	for _, attr in { "Plot", "CarryingUid", "CarryingSpecies", "RaidHudActive" } do
		player:GetAttributeChangedSignal(attr):Connect(render)
	end
	task.spawn(function()
		local dens = workspace:WaitForChild("World"):WaitForChild("Dens")
		for _, den in dens:GetChildren() do
			watchDen(den)
		end
		dens.ChildAdded:Connect(function(den)
			watchDen(den)
			render()
		end)
	end)
	remotes.ChildAdded:Connect(function()
		render()
	end)

	-- Display only; ~10 Hz is plenty for a bar and countdowns.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			render()
		end
	end)
	DenController.onChanged(function()
		render()
	end)
end

return HudController
