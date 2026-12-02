--!strict
--[[
	Theme (owner: ui agent): the F24 design system (design/GDD.md "UI visual style (F24)") as Luau.
	Bright toy buttons on a dark night: saturated gradient fills, a thick near-black outline, a
	darker lip under the face, white text with a dark stroke, violet panels. Every colour, type
	size, radius and stroke lives here; screens and the Ui kit (Raid/Ui.luau) read it, so a
	restyle is a change to this file.

	Fonts (Roblox built-in families only): FredokaOne (display), LuckiestGuy (reward headlines),
	BuilderSansExtraBold (body).

	API (names other agents call):
	  Theme.color.*  Theme.token.*  Theme.rarity.*  Theme.font.*  Theme.type.*  Theme.space.*
	  Theme.radius.*  Theme.stroke.*  Theme.size.*  Theme.MIN_TEXT
	  Theme.corner / outline / padding / gradient / text / bodyText / panel / button / iconButton /
	  chip / bar / orb / scrim / feedback / shadow / badge / icon / strokePx / textStroke
	  Theme.reducedMotion() / Theme.tween() / Theme.upper(s)
]]

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent.Parent:WaitForChild("Sound"):WaitForChild("Audio"))
local SettingsState = require(script.Parent.Parent:WaitForChild("Hud"):WaitForChild("SettingsState"))

local Theme = {}

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- Colour tokens: top, bottom, lip (design/GDD.md "Colours").
export type Token = { top: Color3, bottom: Color3, lip: Color3 }

local function token(top: string, bottom: string, lip: string): Token
	return { top = hex(top), bottom = hex(bottom), lip = hex(lip) }
end

Theme.token = {
	go = token("7CF27A", "2FC152", "1A7F36"),
	info = token("6FD0FF", "2B8CF0", "1A55A8"),
	raid = token("FFB547", "FF6A1F", "B53D0C"),
	danger = token("FF7A7A", "E5323F", "9A1424"),
	gold = token("FFE873", "FFB31F", "B87608"),
	lock = token("C59BFF", "7E45F0", "4E22A6"),
	neutral = token("B9BCD0", "7F84A3", "4F536E"),
	panel = token("4B37A6", "2C1F6E", "2C1F6E"),
	panelInset = token("5A46BE", "4936A6", "4936A6"),
	panelSunken = token("1C1350", "1C1350", "1C1350"),
	glow = token("7DF9FF", "1FC2F0", "0E7FA8"),
	shard = token("FF9BF2", "D94BD0", "8E2A8A"),
} :: { [string]: Token }

-- Rarity tiers: chip and card fills, top to bottom. The tier word is always written too.
Theme.rarity = {
	Common = { top = hex("E3E7F0"), bottom = hex("A9B0C4") },
	Uncommon = { top = hex("7CF08A"), bottom = hex("2DBE4E") },
	Rare = { top = hex("6CC8FF"), bottom = hex("2286F0") },
	Epic = { top = hex("D08CFF"), bottom = hex("9140F0") },
	Legendary = { top = hex("FFE36B"), bottom = hex("FFAA14") },
	Mythic = { top = hex("FF8CC6"), bottom = hex("F0307E") },
	Secret = { top = hex("FF5C7A"), bottom = hex("C77DFF") },
} :: { [string]: { top: Color3, bottom: Color3 } }
Theme.SECRET_RAINBOW = { "FF5C7A", "FFD84D", "5CF2A0", "5CC8FF", "C77DFF" }

-- Flat colours. The accent keys hold each token's TOP colour so old callers that pass a flat
-- colour (`Theme.button(..., Theme.color.go, ...)`) get the full gradient-and-lip look.
Theme.color = {
	night950 = hex("070A1A"),
	night900 = hex("140A26"), -- the outline colour
	outline = hex("140A26"),
	panel = hex("4B37A6"),
	panelRaised = hex("5A46BE"),
	panelSunken = hex("1C1350"),
	line = hex("7A66D6"),
	ink = hex("FFFFFF"),
	inkDim = hex("E4DEFF"),
	inkMute = hex("BDB2EE"),
	onAccent = hex("FFFFFF"), -- text on every accent fill (white, stroked)
	glow = hex("7DF9FF"),
	glowDeep = hex("1FC2F0"),
	glowText = hex("8AF7FF"),
	go = hex("7CF27A"),
	info = hex("6FD0FF"),
	gold = hex("FFE873"),
	goldText = hex("FFD84D"),
	lock = hex("C59BFF"),
	revenge = hex("FF7A7A"),
	revengeDeep = hex("E5323F"),
	raid = hex("FFB547"),
	shard = hex("FF9BF2"),
	safe = hex("2E7D5B"),
	disabled = hex("B9BCD0"),
	onDisabled = hex("FFFFFF"),
	cantAfford = hex("FF5A5A"),
	tier = {
		Common = hex("E3E7F0"),
		Uncommon = hex("7CF08A"),
		Rare = hex("6CC8FF"),
		Epic = hex("D08CFF"),
		Legendary = hex("FFE36B"),
		Mythic = hex("FF8CC6"),
		Secret = hex("FF5C7A"),
	},
}
Theme.scrimTransparency = 0.4
Theme.shadowTransparency = 0.55

-- Look-up from a flat top colour to its token, so recolouring a button with a flat colour works.
local TOP_LOOKUP: { [string]: Token } = {}
for _, t in Theme.token do
	TOP_LOOKUP[t.top:ToHex()] = t
end
TOP_LOOKUP[Theme.color.disabled:ToHex()] = Theme.token.neutral

-- Token for a flat colour: a named token when it matches a top colour, else a derived shade.
function Theme.tokenFor(c: Color3): Token
	local known = TOP_LOOKUP[c:ToHex()]
	if known then
		return known
	end
	return { top = c, bottom = c:Lerp(Color3.new(0, 0, 0), 0.22), lip = c:Lerp(Color3.new(0, 0, 0), 0.5) }
end

-- Fonts as Font objects (spec) and as Enum.Font (what existing callers assign).
Theme.font = {
	display = Font.new("rbxasset://fonts/families/FredokaOne.json"),
	reward = Font.new("rbxasset://fonts/families/LuckiestGuy.json"),
	body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold),
}
Theme.display = Enum.Font.FredokaOne
Theme.reward = Enum.Font.LuckiestGuy
Theme.body = Enum.Font.BuilderSansExtraBold

-- Max text sizes in px. Use with Theme.text. Nothing renders below MIN_TEXT.
Theme.type = {
	heroNumber = 56,
	hero = 56,
	titleLg = 32,
	title = 30,
	buttonText = 24,
	number = 32,
	numberSm = 20,
	body = 18,
	label = 16,
	iconLabel = 18,
	caption = 15,
}
Theme.MIN_TEXT = 14

Theme.space = { s1 = 4, s2 = 8, s3 = 12, s4 = 16, s6 = 24, s8 = 32 }
Theme.radius = { sm = 8, md = 10, lg = 12, xl = 14, xl2 = 22, full = 999 }
Theme.stroke = { thin = 2, normal = 3, heavy = 4 }
Theme.size = { tapMin = 44, thumbBtn = 64, orb = 28 }
Theme.CORNER = { button = 0.22, iconButton = 0.26, card = 0.12, pill = 0.5 }

function Theme.upper(s: string): string
	return string.upper(s)
end

----------------------------------------------------------------------------------------------
-- Studio-only test switches (ReplicatedStorage attributes, honoured only when RunService:IsStudio();
-- a live server ignores them). StudioInputMode = "PC" | "Gamepad" | unset forces the input kind
-- (HUD mode, key caps, pad glyphs; HUD layout is chosen at client load, so set it before Play).
-- StudioReduceMotion = true forces Reduce Motion in the live client instance.
----------------------------------------------------------------------------------------------

function Theme.studioFlag(name: string): any
	if not RunService:IsStudio() then
		return nil
	end
	return ReplicatedStorage:GetAttribute(name)
end

-- "PC", "Gamepad" or nil.
function Theme.studioInputMode(): string?
	local v = Theme.studioFlag("StudioInputMode")
	if v == "PC" or v == "Gamepad" then
		return v
	end
	return nil
end

function Theme.touchEnabled(): boolean
	if Theme.studioInputMode() then
		return false
	end
	return UserInputService.TouchEnabled
end

function Theme.keyboardEnabled(): boolean
	local m = Theme.studioInputMode()
	if m then
		return m == "PC"
	end
	return UserInputService.KeyboardEnabled
end

----------------------------------------------------------------------------------------------
-- Motion
----------------------------------------------------------------------------------------------

-- True when the player (the in-game Options toggle) or the platform asks for no motion.
function Theme.reducedMotion(): boolean
	if SettingsState.get().reducedMotion then
		return true
	end
	if Theme.studioFlag("StudioReduceMotion") == true then
		return true
	end
	local ok, v = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and v == true
end

-- Tween that applies the goal instantly under Reduce Motion. Returns the Tween, or nil if instant.
function Theme.tween(instance: Instance, info: TweenInfo, goal: { [string]: any }): Tween?
	if Theme.reducedMotion() then
		for k, v in goal do
			(instance :: any)[k] = v
		end
		return nil
	end
	local t = TweenService:Create(instance, info, goal)
	t:Play()
	return t
end

----------------------------------------------------------------------------------------------
-- Strokes (px by viewport)
----------------------------------------------------------------------------------------------

local STROKE_PX = {
	phone = { button = 3, chip = 2, card = 2.5, panel = 4 },
	pc = { button = 4, chip = 2.5, card = 3, panel = 5 },
}

-- Phone = the safe short side is 450 px or less (801x413 minus the top bar gives 355).
function Theme.isPhone(): boolean
	local cam = workspace.CurrentCamera
	if not cam then
		return UserInputService.TouchEnabled
	end
	local v = cam.ViewportSize
	local inset = GuiService.TopbarInset.Height
	return math.min(v.X, v.Y - inset) <= 450
end

function Theme.strokePx(kind: string): number
	local set = if Theme.isPhone() then STROKE_PX.phone else STROKE_PX.pc
	return (set :: { [string]: number })[kind] or 3
end

local sized: { [UIStroke]: string } = setmetatable({}, { __mode = "k" }) :: any
local watching = false
local function watchViewport()
	if watching then
		return
	end
	watching = true
	local function refresh()
		for s, kind in sized do
			s.Thickness = Theme.strokePx(kind)
		end
	end
	local conn: RBXScriptConnection? = nil
	local function hook()
		if conn then
			conn:Disconnect()
		end
		local cam = workspace.CurrentCamera
		if cam then
			conn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
		end
		refresh()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hook)
	hook()
end

-- Border stroke whose thickness follows the viewport (kind: button, chip, card, panel).
function Theme.border(parent: Instance, kind: string, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.color.outline
	s.Thickness = Theme.strokePx(kind)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	sized[s] = kind
	watchViewport()
	return s
end

----------------------------------------------------------------------------------------------
-- Small builders
----------------------------------------------------------------------------------------------

function Theme.corner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function scaleCorner(parent: Instance, share: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(share, 0)
	c.Parent = parent
	return c
end
Theme.scaleCorner = scaleCorner

function Theme.outline(parent: Instance, thickness: number?, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.color.outline
	s.Thickness = thickness or Theme.stroke.normal
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

-- Text stroke: Contextual, bevelled, fixed size (a scaled stroke misbehaves under UIScale).
function Theme.textStroke(label: GuiObject, px: number, color: Color3?): UIStroke
	local existing = label:FindFirstChildOfClass("UIStroke")
	local s = existing or Instance.new("UIStroke")
	s.Color = color or Theme.color.outline
	s.Thickness = px
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	pcall(function()
		(s :: any).StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
	end)
	s.Parent = label
	return s
end

function Theme.padding(parent: Instance, px: number, py: number?): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, py or px)
	p.PaddingBottom = UDim.new(0, py or px)
	p.Parent = parent
	return p
end

-- Gradient, top to bottom. `spec` is a token name or Token (a colour gradient on a white fill), or
-- a number (the old API: a white-to-grey shade over the frame's own colour).
function Theme.gradient(parent: Instance, spec: (string | Token | number)?): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if type(spec) == "string" or type(spec) == "table" then
		local t: Token = if type(spec) == "string" then (Theme.token :: any)[spec] else spec :: Token
		g.Color = ColorSequence.new(t.top, t.bottom)
		if parent:IsA("GuiObject") then
			parent.BackgroundColor3 = Color3.new(1, 1, 1)
		end
	else
		local amount = spec or 0.12
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1 - amount, 1 - amount, 1 - amount))
	end
	g.Parent = parent
	return g
end

-- A TextScaled label capped at a style size (Min is MIN_TEXT). Display text gets a 2 px stroke.
function Theme.text(parent: Instance, size: number, color: Color3?, display: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = "" -- Roblox's default is "Label"; every caller sets real text or leaves it empty
	l.Font = if display == false then Theme.body else Theme.display
	l.TextColor3 = color or Theme.color.ink
	l.TextScaled = true
	l.Size = UDim2.fromScale(1, 1)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.max(size, Theme.MIN_TEXT)
	limit.MinTextSize = Theme.MIN_TEXT
	limit.Parent = l
	if display ~= false then
		Theme.textStroke(l, 2)
	end
	l.Parent = parent
	return l
end

-- Body text: BuilderSans ExtraBold, no stroke on panels (pass `overWorld` for 1.5 px).
function Theme.bodyText(parent: Instance, size: number, color: Color3?, overWorld: boolean?): TextLabel
	local l = Theme.text(parent, size, color or Theme.color.ink, false)
	if overWorld then
		Theme.textStroke(l, 1.5)
	end
	return l
end

-- Panel: royal-violet gradient, 4/5 px outline, rounded 16 (phone) or 20 (PC).
function Theme.panel(parent: Instance, name: string, size: UDim2, position: UDim2, fill: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = position
	f.BorderSizePixel = 0
	Theme.corner(f, if Theme.isPhone() then 16 else 20)
	Theme.border(f, "panel")
	if fill == nil or fill == Theme.color.panel then
		Theme.gradient(f, "panel")
	elseif fill == Theme.color.panelSunken then
		f.BackgroundColor3 = fill
	else
		f.BackgroundColor3 = fill
		Theme.gradient(f, 0.08)
	end
	f.Parent = parent
	return f
end

-- Drop shadow: a `shadow` frame behind `target` (a sibling), offset down by 0.025 of its height
-- (at least 4 px), no blur. It follows the target's position, size, anchor and visibility.
function Theme.shadow(target: GuiObject, radius: UDim?): Frame
	local s = Instance.new("Frame")
	s.Name = target.Name .. "Shadow"
	s.BackgroundColor3 = Color3.new(0, 0, 0)
	s.BackgroundTransparency = Theme.shadowTransparency
	s.BorderSizePixel = 0
	s.Active = false
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0.18, 0)
	c.Parent = s
	local function sync()
		s.AnchorPoint = target.AnchorPoint
		s.Size = target.Size
		local h = target.AbsoluteSize.Y
		local dy = math.max(4, math.floor(h * 0.025 + 0.5))
		local p = target.Position
		s.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + dy)
		s.Visible = target.Visible
		s.ZIndex = math.max(0, target.ZIndex - 1)
	end
	for _, prop in { "Position", "Size", "AnchorPoint", "Visible", "AbsoluteSize", "ZIndex" } do
		target:GetPropertyChangedSignal(prop):Connect(sync)
	end
	s.Parent = target.Parent
	sync()
	return s
end

----------------------------------------------------------------------------------------------
-- Buttons: lip, face, shine, hover and press
----------------------------------------------------------------------------------------------

local LIP_SHARE = 0.1
local PRESS_PX = 3

-- Recolour a Theme button from a flat colour (the holder's BackgroundColor3 is the colour knob,
-- so every old `b.BackgroundColor3 = ...` caller keeps working).
local function applyFill(b: GuiObject, color: Color3)
	local face = b:FindFirstChild("Face") :: Frame?
	local lip = b:FindFirstChild("Lip") :: Frame?
	if not face or not lip then
		return
	end
	local t = Theme.tokenFor(color)
	local g = face:FindFirstChildOfClass("UIGradient")
	if g then
		g.Color = ColorSequence.new(t.top, t.bottom)
	end
	lip.BackgroundColor3 = t.lip
end

local function fitCorner(c: UICorner, round: boolean?, share: number)
	c.CornerRadius = UDim.new(if round then 0.5 else share, 0)
end

-- Hover, press and sound for any button (the one place the game defines them). A Theme button's
-- own size and hit area NEVER change (a shrinking button moves its edge from under the pointer,
-- MouseLeave fires and Activated is lost). Press drops the face onto the lip by moving every
-- child except the lip down a few px (Theme.tween: instant under Reduce Motion); hover lays a
-- white glint over the face, the outline stays dark. Sounds are named cues (uiHover, uiClick).
-- Other buttons (no Face) get a click-through Shade overlay and a white rim on hover.
local PRESS_SCALE = 0.94

-- The gamepad selection highlight: a gold rounded ring around whichever button is selected. One
-- shared template; Roblox clones it onto the selected object.
local selectionTemplate: Frame? = nil
function Theme.selectionImage(): Frame
	if not selectionTemplate then
		local f = Instance.new("Frame")
		f.Name = "SelectionRing"
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Size = UDim2.new(1, 8, 1, 8)
		f.Position = UDim2.fromOffset(-4, -4)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.22, 0)
		c.Parent = f
		local st = Instance.new("UIStroke")
		st.Color = Theme.color.goldText
		st.Thickness = 4
		st.Parent = f
		selectionTemplate = f
	end
	return selectionTemplate :: Frame
end

-- True with a keyboard and no touch (the PC layout): key letters show on buttons only then.
function Theme.pcKeys(): boolean
	return Theme.keyboardEnabled() and not Theme.touchEnabled()
end

-- A small dark key cap on a button's top-left corner ("R", "1"). PC only: returns nil elsewhere.
function Theme.keyBadge(button: GuiObject, label: string, force: boolean?): Frame?
	local old = button:FindFirstChild("KeyCap")
	if old then
		old:Destroy()
	end
	if not force and not Theme.pcKeys() then
		return nil
	end
	local f = Instance.new("Frame")
	f.Name = "KeyCap"
	f.AnchorPoint = Vector2.new(0, 0)
	f.Position = UDim2.fromOffset(2, 2)
	f.Size = UDim2.fromOffset(if #label > 1 then 28 else 20, 20)
	f.BackgroundColor3 = Color3.fromHex("1A1633")
	f.BackgroundTransparency = 0.1
	f.BorderSizePixel = 0
	f.Active = false
	f.ZIndex = button.ZIndex + 7
	Theme.corner(f, 6)
	local t = Theme.text(f, 14, Color3.new(1, 1, 1), true)
	t.Size = UDim2.fromScale(1, 1)
	t.Text = label
	t.ZIndex = f.ZIndex + 1
	f.Parent = button
	return f
end

function Theme.feedback(b: GuiButton)
	b.SelectionImageObject = Theme.selectionImage()
	local face = b:FindFirstChild("Face") :: Frame?
	if face then
		local glint = Instance.new("Frame")
		glint.Name = "Glint"
		glint.Size = UDim2.fromScale(1, 1)
		glint.BackgroundColor3 = Color3.new(1, 1, 1)
		glint.BackgroundTransparency = 0.86
		glint.BorderSizePixel = 0
		glint.Active = false
		glint.Visible = false
		glint.ZIndex = face.ZIndex
		local fc = face:FindFirstChildOfClass("UICorner")
		local gc = Instance.new("UICorner")
		gc.CornerRadius = if fc then fc.CornerRadius else UDim.new(0.22, 0)
		gc.Parent = glint
		glint.Parent = face
		local hovering, pressing = false, false
		local home: { [GuiObject]: UDim2 } = {}
		local function apply()
			glint.Visible = hovering or pressing
			for _, child in b:GetChildren() do
				if child:IsA("GuiObject") and child.Name ~= "Lip" then
					local base = home[child]
					if pressing then
						if not base then
							base = child.Position
							home[child] = base
						end
						local p = base :: UDim2
						Theme.tween(
							child,
							TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + PRESS_PX) }
						)
					elseif base then
						Theme.tween(
							child,
							TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{ Position = base }
						)
						home[child] = nil
					end
				end
			end
		end
		b.MouseEnter:Connect(function()
			hovering = true
			apply()
			Audio.play("uiHover")
		end)
		b.MouseLeave:Connect(function()
			hovering = false
			apply()
		end)
		-- Gamepad: moving the selection onto a button is its hover.
		b.SelectionGained:Connect(function()
			hovering = true
			apply()
			Audio.play("uiHover")
		end)
		b.SelectionLost:Connect(function()
			hovering = false
			apply()
		end)
		b.InputBegan:Connect(function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.ButtonA
			then
				pressing = true
				apply()
				Audio.play("uiClick")
				local conn: RBXScriptConnection
				conn = input.Changed:Connect(function()
					if
						input.UserInputState == Enum.UserInputState.End
						or input.UserInputState == Enum.UserInputState.Cancel
					then
						conn:Disconnect()
						pressing = false
						apply()
					end
				end)
			end
		end)
		return
	end

	local rim = b:FindFirstChildOfClass("UIStroke")
	local rimColor = if rim then rim.Color else Theme.color.outline
	local shade = b:FindFirstChild("Shade") :: Frame?
	if not shade then
		local s = Instance.new("Frame")
		s.Name = "Shade"
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(0.5, 0.5)
		s.Size = UDim2.fromScale(1, 1)
		s.BackgroundColor3 = Theme.color.outline
		s.BackgroundTransparency = 0.78
		s.BorderSizePixel = 0
		s.Active = false
		s.Visible = false
		s.ZIndex = b.ZIndex + 5
		local c = b:FindFirstChildOfClass("UICorner")
		local sc = Instance.new("UICorner")
		sc.CornerRadius = if c then c.CornerRadius else UDim.new(0, Theme.radius.lg)
		sc.Parent = s
		local us = Instance.new("UIScale")
		us.Scale = PRESS_SCALE
		us.Parent = s
		s.Parent = b
		shade = s
	end
	local hovering, pressing = false, false
	local function apply()
		if shade then
			shade.Visible = pressing
		end
		if rim then
			rim.Color = if hovering or pressing then Theme.color.ink else rimColor
		end
	end
	b.MouseEnter:Connect(function()
		hovering = true
		apply()
		Audio.play("uiHover")
	end)
	b.MouseLeave:Connect(function()
		hovering = false
		apply()
	end)
	b.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			pressing = true
			apply()
			Audio.play("uiClick")
			local conn: RBXScriptConnection
			conn = input.Changed:Connect(function()
				if
					input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel
				then
					conn:Disconnect()
					pressing = false
					apply()
				end
			end)
		end
	end)
end

-- Chunky button: a transparent TextButton (the tap target) holding a Lip frame, a Face frame (inset
-- by the lip height) and a Shine over the top 45%, then the white stroked Title. Recolour with
-- `b.BackgroundColor3 = flatColour`; the holder stays transparent and the face follows.
function Theme.button(
	parent: Instance,
	name: string,
	text: string,
	fill: Color3,
	size: UDim2,
	round: boolean?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AutoButtonColor = false
	b.Active = true
	local lip = Instance.new("Frame")
	lip.Name = "Lip"
	lip.Size = UDim2.fromScale(1, 1)
	lip.BorderSizePixel = 0
	lip.Active = false
	fitCorner(scaleCorner(lip, 0.22), round, Theme.CORNER.button)
	Theme.border(lip, "button")
	lip.Parent = b
	local face = Instance.new("Frame")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1 - LIP_SHARE)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.Active = false
	fitCorner(scaleCorner(face, 0.22), round, Theme.CORNER.button)
	Theme.border(face, "button")
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Parent = face
	face.Parent = b
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.AnchorPoint = Vector2.new(0.5, 0)
	shine.Position = UDim2.fromScale(0.5, 0.04)
	shine.Size = UDim2.fromScale(0.92, 0.45)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.Active = false
	scaleCorner(shine, 0.4)
	local sg = Instance.new("UIGradient")
	sg.Rotation = 90
	sg.Transparency = NumberSequence.new(0.65, 1)
	sg.Parent = shine
	shine.Parent = face
	b.BackgroundColor3 = fill
	applyFill(b, fill)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		applyFill(b, b.BackgroundColor3)
	end)
	b.Parent = parent
	local t = Theme.text(b, Theme.type.buttonText, Theme.color.onAccent)
	t.Name = "Title"
	t.Text = text
	t.Size = UDim2.new(1, -10, 0.9, -8)
	t.Position = UDim2.fromOffset(5, 4)
	Theme.textStroke(t, 2.5)
	Theme.feedback(b)
	return b
end

-- Colour of a mutation tag (Shiny, Moonlit, Haunted, Golden); anything else gets the neutral colour.
function Theme.mutationColor(mutation: string): Color3
	local map: { [string]: Color3 } = {
		Shiny = Theme.color.glow,
		Moonlit = Theme.color.info,
		Haunted = Theme.color.lock,
		Golden = Theme.color.gold,
	}
	return map[mutation] or Theme.color.panelRaised
end

-- Red X close button (danger token, white X icon). Anchored to the top right corner of `parent`,
-- overlapping it by 30%; 44 to 56 px square. Callers connect Activated.
function Theme.closeX(parent: Instance): TextButton
	-- 52 px (tapMin + 8): a thumb on a phone lands on it first time; the X sits at the corner with half
	-- of it outside the panel, so a smaller target was easy to miss (fixlist 61).
	local hit = Theme.size.tapMin + 8
	local b = Theme.button(parent, "Close", "", Theme.color.revenge, UDim2.fromOffset(hit, hit))
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -6, 0, 6)
	local holder = Instance.new("Frame")
	holder.Name = "IconHolder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.45)
	holder.Size = UDim2.fromScale(0.5, 0.5)
	holder.Active = false
	holder.ZIndex = b.ZIndex + 2
	holder.Parent = b
	Theme.icon("close", holder, Color3.new(1, 1, 1))
	return b
end

-- Title ribbon overlapping the top edge of a panel: accent gradient, outline, white stroked title.
function Theme.ribbon(parent: Instance, title: string, accent: Color3): (Frame, TextLabel)
	local r = Instance.new("Frame")
	r.Name = "Ribbon"
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromScale(0.5, 0)
	r.Size = UDim2.new(0.7, 0, 0, 40)
	r.BackgroundColor3 = Color3.new(1, 1, 1)
	r.BorderSizePixel = 0
	r.Active = false
	Theme.corner(r, 12)
	Theme.border(r, "card")
	Theme.gradient(r, Theme.tokenFor(accent))
	local t = Theme.text(r, Theme.type.title, Color3.new(1, 1, 1))
	t.Name = "Title"
	t.Text = title
	t.Size = UDim2.new(1, -16, 1, -6)
	t.Position = UDim2.fromOffset(8, 3)
	r.Parent = parent
	return r, t
end

-- The button's face frame (for icons and fills that belong on the face).
function Theme.face(b: GuiObject): Frame
	return b:FindFirstChild("Face") :: Frame
end

-- Icon-over-label square button: icon in the upper 60%, a one-word label straddling the bottom
-- edge (box 1.15x the button width so "Critters" fits at 14 px or more).
function Theme.iconButton(
	parent: Instance,
	name: string,
	label: string,
	fill: Color3,
	iconName: string,
	size: UDim2,
	round: boolean?
): TextButton
	local b = Theme.button(parent, name, label, fill, size, round)
	local t = b:FindFirstChild("Title") :: TextLabel
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromScale(1.15, 0.3)
	t.Position = UDim2.fromScale(0.5, 0.86)
	t.ZIndex = b.ZIndex + 3
	local limit = t:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = Theme.type.iconLabel
	end
	t.Text = if round then "" else label
	local holder = Instance.new("Frame")
	holder.Name = "IconHolder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.fromScale(0.5, if round then 0.14 else 0.1)
	holder.Size = UDim2.fromScale(if round then 0.6 else 0.56, if round then 0.6 else 0.5)
	holder.Active = false
	holder.ZIndex = b.ZIndex + 2
	holder.Parent = b
	local ic = Theme.icon(iconName, holder, Color3.new(1, 1, 1))
	ic.Name = "Icon"
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	return b
end

-- Count badge on a button corner (danger token). `count` 0 hides it.
function Theme.badge(button: GuiObject): (Frame, (count: number) -> ())
	local f = Instance.new("Frame")
	f.Name = "Badge"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.92, 0.08)
	f.Size = UDim2.fromScale(0.42, 0.42)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Active = false
	f.Visible = false
	f.ZIndex = button.ZIndex + 6
	scaleCorner(f, 0.5)
	Theme.gradient(f, "danger")
	Theme.border(f, "chip")
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = f
	local n = Theme.text(f, 18, Theme.color.ink)
	n.Name = "Count"
	n.ZIndex = f.ZIndex + 1
	n.Size = UDim2.fromScale(0.9, 0.9)
	n.Position = UDim2.fromScale(0.05, 0.05)
	f.Parent = button
	return f,
		function(count: number)
			f.Visible = count > 0
			n.Text = if count > 99 then "99+" else tostring(count)
		end
end

-- Pill / chip: 2 px outline, fully rounded, gradient from the fill's token, white stroked text.
function Theme.chip(parent: Instance, name: string, text: string, fill: Color3, textColor: Color3?): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(160, 26)
	scaleCorner(f, Theme.CORNER.pill)
	Theme.border(f, "chip")
	if fill == Theme.color.panelSunken then
		f.BackgroundColor3 = fill
	elseif fill == Theme.color.panelRaised then
		Theme.gradient(f, "panelInset")
	else
		local tier: Token? = nil
		for tierName, c in Theme.color.tier do
			if c == fill then
				local r = Theme.rarity[tierName]
				tier = { top = r.top, bottom = r.bottom, lip = r.bottom }
			end
		end
		Theme.gradient(f, tier or Theme.tokenFor(fill))
	end
	f.Parent = parent
	local t = Theme.text(f, Theme.type.caption + 3, textColor or Theme.color.ink)
	t.Name = "Text"
	t.Text = text
	t.Size = UDim2.new(1, -12, 1, -4)
	t.Position = UDim2.fromOffset(6, 2)
	return f, t
end

export type Bar = { track: Frame, fill: Frame, set: (share: number, full: boolean) -> () }

-- Progress bar: sunken well, outline, glow fill gradient; `full` turns it gold.
function Theme.bar(parent: Instance, name: string, height: number): Bar
	local track = Instance.new("Frame")
	track.Name = name
	track.Size = UDim2.new(1, 0, 0, height)
	track.BackgroundColor3 = Theme.color.panelSunken
	track.BorderSizePixel = 0
	scaleCorner(track, 0.5)
	Theme.border(track, "chip")
	track.Parent = parent
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BorderSizePixel = 0
	scaleCorner(fill, 0.5)
	local g = Theme.gradient(fill, "glow")
	fill.Parent = track
	return {
		track = track,
		fill = fill,
		set = function(share: number, full: boolean)
			fill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
			local t = if full then Theme.token.gold else Theme.token.glow
			g.Color = ColorSequence.new(t.top, t.bottom)
		end,
	}
end

-- The Glow orb: a glow disc with a highlight dot, drawn from shapes (no art asset).
function Theme.orb(parent: Instance, diameter: number): Frame
	local o = Instance.new("Frame")
	o.Name = "Orb"
	o.Size = UDim2.fromOffset(diameter, diameter)
	o.BorderSizePixel = 0
	scaleCorner(o, 0.5)
	Theme.gradient(o, "glow")
	Theme.border(o, "chip")
	local dot = Instance.new("Frame")
	dot.Name = "Highlight"
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BackgroundTransparency = 0.15
	dot.BorderSizePixel = 0
	dot.Position = UDim2.fromScale(0.2, 0.16)
	dot.Size = UDim2.fromScale(0.26, 0.26)
	scaleCorner(dot, 0.5)
	dot.Parent = o
	o.Parent = parent
	return o
end

-- Full-screen scrim for popups.
function Theme.scrim(parent: Instance, name: string): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromHex("070A1A")
	f.BackgroundTransparency = Theme.scrimTransparency
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

----------------------------------------------------------------------------------------------
-- Icons built from UI primitives (no text glyphs, no images)
----------------------------------------------------------------------------------------------

type Shape = {
	x: number,
	y: number,
	w: number,
	h: number,
	rot: number?,
	color: Color3?,
	round: number?,
	noStroke: boolean?,
	ring: boolean?,
}

local function shape(parent: Instance, s: Shape, defaultColor: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(s.x + s.w / 2, s.y + s.h / 2)
	f.Size = UDim2.fromScale(s.w, s.h)
	f.Rotation = s.rot or 0
	f.BorderSizePixel = 0
	f.Active = false
	f.BackgroundColor3 = s.color or defaultColor
	if s.ring then
		f.BackgroundTransparency = 1
	end
	if s.round and s.round > 0 then
		scaleCorner(f, s.round)
	end
	if s.ring then
		local st = Instance.new("UIStroke")
		st.Color = s.color or defaultColor
		st.Thickness = 4
		st.Parent = f
	elseif not s.noStroke then
		local st = Instance.new("UIStroke")
		st.Color = Theme.color.outline
		st.Thickness = 2
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = f
	end
	f.Parent = parent
	return f
end

local function dark(c: Color3?): Color3
	return c or Theme.color.outline
end

-- Each icon is a list of shapes in a unit square, drawn in order. `fillColor` is the body colour
-- (white by default); `accent` is the dark mark colour (outline colour by default).
local ICONS: { [string]: (fill: Color3, accent: Color3) -> { Shape } } = {
	close = function(f)
		return {
			-- Two plain white bars, no outline: an outline on each bar made the crossing read as "%".
			{ x = 0.04, y = 0.36, w = 0.92, h = 0.28, rot = 45, color = f, round = 0.5, noStroke = true },
			{ x = 0.04, y = 0.36, w = 0.92, h = 0.28, rot = -45, color = f, round = 0.5, noStroke = true },
		}
	end,
	orb = function()
		return {
			{ x = 0.06, y = 0.06, w = 0.88, h = 0.88, color = Theme.color.glow, round = 0.5 },
			{ x = 0.24, y = 0.2, w = 0.24, h = 0.24, color = Color3.new(1, 1, 1), round = 0.5, noStroke = true },
		}
	end,
	egg = function(f, a)
		return {
			{ x = 0.2, y = 0.06, w = 0.6, h = 0.88, color = f, round = 0.5 },
			{ x = 0.34, y = 0.38, w = 0.14, h = 0.14, color = a, round = 0.5, noStroke = true },
			{ x = 0.54, y = 0.55, w = 0.14, h = 0.14, color = a, round = 0.5, noStroke = true },
			{ x = 0.36, y = 0.68, w = 0.1, h = 0.1, color = a, round = 0.5, noStroke = true },
		}
	end,
	padlock = function(f, a)
		return {
			{ x = 0.28, y = 0.08, w = 0.44, h = 0.58, color = f, round = 0.5, ring = true },
			{ x = 0.16, y = 0.44, w = 0.68, h = 0.5, color = f, round = 0.2 },
			{ x = 0.44, y = 0.58, w = 0.12, h = 0.2, color = a, round = 0.4, noStroke = true },
		}
	end,
	house = function(f, a)
		return {
			{ x = 0.24, y = 0.08, w = 0.52, h = 0.52, rot = 45, color = f, round = 0.1 },
			{ x = 0.2, y = 0.44, w = 0.6, h = 0.46, color = f, round = 0.08 },
			{ x = 0.43, y = 0.62, w = 0.14, h = 0.28, color = a, round = 0.2, noStroke = true },
		}
	end,
	paw = function(f)
		return {
			{ x = 0.26, y = 0.48, w = 0.48, h = 0.42, color = f, round = 0.5 },
			{ x = 0.06, y = 0.36, w = 0.2, h = 0.24, color = f, round = 0.5 },
			{ x = 0.26, y = 0.12, w = 0.2, h = 0.26, color = f, round = 0.5 },
			{ x = 0.54, y = 0.12, w = 0.2, h = 0.26, color = f, round = 0.5 },
			{ x = 0.74, y = 0.36, w = 0.2, h = 0.24, color = f, round = 0.5 },
		}
	end,
	gear = function(f, a)
		return {
			{ x = 0.04, y = 0.4, w = 0.92, h = 0.2, color = f, round = 0.2 },
			{ x = 0.04, y = 0.4, w = 0.92, h = 0.2, rot = 60, color = f, round = 0.2 },
			{ x = 0.04, y = 0.4, w = 0.92, h = 0.2, rot = -60, color = f, round = 0.2 },
			{ x = 0.16, y = 0.16, w = 0.68, h = 0.68, color = f, round = 0.5 },
			{ x = 0.38, y = 0.38, w = 0.24, h = 0.24, color = a, round = 0.5, noStroke = true },
		}
	end,
	scroll = function(f, a)
		return {
			{ x = 0.16, y = 0.08, w = 0.68, h = 0.84, color = f, round = 0.14 },
			{ x = 0.28, y = 0.26, w = 0.44, h = 0.08, color = a, round = 0.5, noStroke = true },
			{ x = 0.28, y = 0.44, w = 0.44, h = 0.08, color = a, round = 0.5, noStroke = true },
			{ x = 0.28, y = 0.62, w = 0.3, h = 0.08, color = a, round = 0.5, noStroke = true },
		}
	end,
	flag = function(f)
		return {
			{ x = 0.2, y = 0.06, w = 0.1, h = 0.88, color = f, round = 0.4 },
			{ x = 0.3, y = 0.1, w = 0.56, h = 0.42, color = f, round = 0.12 },
		}
	end,
	diamond = function(f)
		return { { x = 0.2, y = 0.2, w = 0.6, h = 0.6, rot = 45, color = f, round = 0.1 } }
	end,
	clock = function(f, a)
		return {
			{ x = 0.06, y = 0.06, w = 0.88, h = 0.88, color = f, round = 0.5 },
			{ x = 0.46, y = 0.2, w = 0.08, h = 0.34, color = a, round = 0.5, noStroke = true },
			{ x = 0.46, y = 0.46, w = 0.28, h = 0.08, color = a, round = 0.5, noStroke = true },
		}
	end,
	arrow = function(f)
		-- Points right: a stem and a rotated-square head.
		return {
			{ x = 0.04, y = 0.4, w = 0.6, h = 0.2, color = f, round = 0.3 },
			{ x = 0.42, y = 0.24, w = 0.4, h = 0.4, rot = 45, color = f, round = 0.08 },
			{ x = 0.04, y = 0.4, w = 0.5, h = 0.2, color = f, round = 0.3, noStroke = true },
		}
	end,
	sparkle = function(f)
		return {
			{ x = 0.44, y = 0.04, w = 0.12, h = 0.92, color = f, round = 0.5 },
			{ x = 0.04, y = 0.44, w = 0.92, h = 0.12, color = f, round = 0.5 },
			{ x = 0.2, y = 0.2, w = 0.6, h = 0.6, rot = 45, color = f, round = 0.1 },
		}
	end,
	mask = function(f, a)
		return {
			{ x = 0.06, y = 0.26, w = 0.88, h = 0.48, color = f, round = 0.3 },
			{ x = 0.18, y = 0.4, w = 0.24, h = 0.16, rot = 15, color = a, round = 0.5, noStroke = true },
			{ x = 0.58, y = 0.4, w = 0.24, h = 0.16, rot = -15, color = a, round = 0.5, noStroke = true },
		}
	end,
	storefront = function(f, a)
		return {
			{ x = 0.18, y = 0.38, w = 0.64, h = 0.52, color = f, round = 0.06 },
			{ x = 0.06, y = 0.1, w = 0.88, h = 0.3, color = f, round = 0.16 },
			{ x = 0.24, y = 0.12, w = 0.1, h = 0.26, color = a, noStroke = true },
			{ x = 0.46, y = 0.12, w = 0.1, h = 0.26, color = a, noStroke = true },
			{ x = 0.68, y = 0.12, w = 0.1, h = 0.26, color = a, noStroke = true },
			{ x = 0.42, y = 0.58, w = 0.16, h = 0.32, color = a, round = 0.15, noStroke = true },
		}
	end,
	bolt = function(f)
		return {
			{ x = 0.3, y = 0.04, w = 0.34, h = 0.56, rot = 22, color = f, round = 0.08 },
			{ x = 0.36, y = 0.4, w = 0.34, h = 0.56, rot = 22, color = f, round = 0.08 },
		}
	end,
	jar = function(f, a)
		return {
			{ x = 0.2, y = 0.3, w = 0.6, h = 0.62, color = f, round = 0.22 },
			{ x = 0.16, y = 0.08, w = 0.68, h = 0.2, color = f, round = 0.3 },
			{ x = 0.3, y = 0.52, w = 0.4, h = 0.28, color = Theme.color.glow, round = 0.4, noStroke = true },
			{ x = 0.28, y = 0.36, w = 0.1, h = 0.16, color = a, round = 0.5, noStroke = true },
		}
	end,
}
Theme.ICON_NAMES = {
	"mask",
	"storefront",
	"paw",
	"house",
	"scroll",
	"gear",
	"close",
	"orb",
	"egg",
	"padlock",
	"jar",
	"bolt",
	"flag",
	"diamond",
	"clock",
	"arrow",
	"sparkle",
}

-- Filled icon in a square frame (aspect locked 1:1). `color` is the body colour (white by
-- default); the dark marks use the outline colour. Returns the frame; size it with Size or by
-- its parent. An approved image could be swapped in here with one line.
function Theme.icon(name: string, parent: Instance, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = "Icon_" .. name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.Active = false
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.Parent = f
	local build = ICONS[name]
	if build then
		local body = color or Color3.new(1, 1, 1)
		for _, s in build(body, dark(nil)) do
			shape(f, s, body)
		end
	end
	f.Parent = parent
	return f
end

return Theme
