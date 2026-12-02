--!strict
--[[
	Ui (owner: ui agent): small widget helpers for the raid screens. Same look as HudController
	(chunky rounded panels, thick outlines, Fredoka numbers); a thin layer over Ui/Theme.luau.
]]

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("Theme"))
local PanelFit = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("PanelFit"))

local Ui = {}

Ui.theme = Theme

-- Legacy names kept so every screen restyles from the theme without edits.
Ui.COLOR = {
	panel = Theme.color.panel,
	row = Theme.color.panelRaised,
	outline = Theme.color.night900,
	text = Theme.color.ink,
	dim = Theme.color.inkDim,
	glow = Theme.color.glow,
	go = Theme.color.go,
	revenge = Theme.color.revenge,
	gold = Theme.color.gold,
	lock = Theme.color.lock,
	safe = Theme.color.safe,
	disabled = Theme.color.disabled,
}
Ui.DISPLAY = Theme.display
Ui.BODY = Theme.body

function Ui.round(parent: Instance, radius: number)
	Theme.corner(parent, radius)
end

function Ui.outline(parent: Instance, thickness: number)
	Theme.outline(parent, thickness)
end

function Ui.label(parent: Instance, font: Enum.Font, maxSize: number, color: Color3?): TextLabel
	local l = Theme.text(parent, maxSize, color, true)
	l.Font = font
	return l
end

function Ui.panel(parent: Instance, name: string, size: UDim2, position: UDim2): Frame
	return Theme.panel(parent, name, size, position)
end

-- Chunky button with one big title. Callers keep height >= 44 px for thumbs.
function Ui.button(parent: Instance, name: string, text: string, color: Color3, size: UDim2): TextButton
	return Theme.button(parent, name, text, color, size)
end

function Ui.setButton(b: TextButton, text: string, color: Color3, enabled: boolean)
	local title = b:FindFirstChild("Title") :: TextLabel
	title.Text = text
	title.TextColor3 = if enabled then Theme.color.onAccent else Theme.color.onDisabled
	b.BackgroundColor3 = if enabled then color else Theme.color.disabled
	b.Active = enabled
end

-- Scroll cue for a ScrollingFrame: a thin fade over its bottom edge and a "More" pill with a down
-- arrow, both shown only while there is more content below. Static (no motion), so Reduce Motion
-- needs nothing. It copies the scroll's position and size, so call it once the scroll is placed.
-- It then shortens the scroll by FOOTER (a share of the parent's height) and puts the pill in that
-- strip, so the pill never sits on a row or a button; the strip is empty while nothing is below.
Ui.SCROLL_FOOTER = 0.1
function Ui.scrollCue(scroll: ScrollingFrame, fadeColor: Color3?, label: string?): Frame
	local overlay = Instance.new("Frame")
	overlay.Name = "ScrollCue"
	overlay.BackgroundTransparency = 1
	overlay.Active = false
	overlay.AnchorPoint = scroll.AnchorPoint
	overlay.Position = scroll.Position
	overlay.Size = scroll.Size - UDim2.fromScale(0, Ui.SCROLL_FOOTER)
	overlay.ZIndex = scroll.ZIndex + 2
	overlay.Visible = false
	local fade = Instance.new("Frame")
	fade.Name = "Fade"
	fade.AnchorPoint = Vector2.new(0, 1)
	fade.Position = UDim2.fromScale(0, 1)
	fade.Size = UDim2.fromScale(1, 0.1)
	fade.BackgroundColor3 = fadeColor or Theme.color.panelSunken
	fade.BorderSizePixel = 0
	fade.Active = false
	fade.ZIndex = overlay.ZIndex
	Theme.corner(fade, Theme.radius.lg)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new(1, 0.05)
	g.Parent = fade
	fade.Parent = overlay
	local pill, pillText = Theme.chip(overlay, "More", label or "More", Theme.color.gold, Theme.color.ink)
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 1, 2) -- in the strip under the scroll, not over its rows
	pill.Size = UDim2.fromScale(0.34, 0.12)
	pill.ZIndex = overlay.ZIndex + 1
	pill.Active = false
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(84, 26)
	limit.MaxSize = Vector2.new(150, 36)
	limit.Parent = pill
	pillText.Size = UDim2.new(0.66, 0, 1, -4)
	pillText.Position = UDim2.new(0.04, 0, 0, 2)
	pillText.ZIndex = pill.ZIndex + 1
	local box = Instance.new("Frame")
	box.Name = "Arrow"
	box.BackgroundTransparency = 1
	box.Active = false
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.82, 0.5)
	box.Size = UDim2.fromScale(0.5, 0.7)
	box.Rotation = 90
	box.ZIndex = pill.ZIndex + 1
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.DominantAxis = Enum.DominantAxis.Height
	ar.Parent = box
	Theme.icon("arrow", box, Color3.new(1, 1, 1))
	box.Parent = pill
	for _, d in pill:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = pill.ZIndex + 1
		end
	end
	overlay.Parent = scroll.Parent
	scroll.Size = overlay.Size
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollingEnabled = true
	local function update()
		local more = scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y - scroll.CanvasPosition.Y
		overlay.Visible = scroll.Visible and more > 6
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(update)
	scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(update)
	scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(update)
	scroll:GetPropertyChangedSignal("Visible"):Connect(update)
	update()
	return overlay
end

-- Centered modal for menu screens: ribbon title, scrolling body, red X close button. Phone first
-- (90% of the screen), capped so a desktop window does not stretch it. Hidden until opened.
-- Returns the frame, the scrolling body (vertical list layout) and the close button.
function Ui.modal(gui: Instance, name: string, title: string, accent: Color3): (Frame, ScrollingFrame, TextButton)
	local f = Ui.panel(gui, name, UDim2.fromScale(0.64, 0.86), UDim2.fromScale(0.58, 0.5))
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	f.ZIndex = 8
	PanelFit.bind(f) -- clear of the touch jump button and thumbstick
	local corner = f:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0, Theme.radius.xl2)
	end
	local rim = f:FindFirstChildOfClass("UIStroke")
	if rim then
		rim.Thickness = Theme.stroke.heavy
	end
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(560, 560)
	cap.Parent = f
	local ribbon = Theme.ribbon(f, title, accent)
	ribbon.ZIndex = 10
	for _, d in ribbon:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 11
		end
	end
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Body"
	scroll.BackgroundColor3 = Theme.color.panelSunken
	scroll.BackgroundTransparency = 0.35
	scroll.BorderSizePixel = 0
	Theme.corner(scroll, Theme.radius.lg)
	scroll.Size = UDim2.new(1, -20, 1, -64)
	scroll.Position = UDim2.fromOffset(10, 52)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 8
	scroll.ZIndex = 9
	scroll.Parent = f
	Ui.scrollCue(scroll, nil, nil)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = scroll
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll
	local close = Theme.closeX(f)
	close.ZIndex = 12
	for _, d in close:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 13
		end
	end
	return f, scroll, close
end

-- A row card for a modal body: dark row color, rounded, fixed height.
function Ui.card(parent: Instance, name: string, order: number, height: number): Frame
	local c = Instance.new("Frame")
	c.Name = name
	c.LayoutOrder = order
	c.Size = UDim2.new(1, -8, 0, height)
	c.BackgroundColor3 = Theme.color.panelRaised
	c.BorderSizePixel = 0
	c.ZIndex = 9
	Theme.corner(c, Theme.radius.lg)
	Theme.outline(c, Theme.stroke.thin)
	c.Parent = parent
	return c
end

-- Short pop-in for a screen that just opened. Skipped entirely under Reduced motion.
function Ui.pop(frame: GuiObject)
	if Theme.reducedMotion() then
		return
	end
	local scale = frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Scale = 0.92
	scale.Parent = frame
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- PC key hint: a small raised cap ("Enter", "Esc", "1") for buttons and cards.
function Ui.keycap(parent: Instance, text: string): Frame
	local cap, label = Theme.chip(parent, "Keycap", text, Theme.color.panelSunken, Theme.color.ink)
	local width = 24 + 8 * #text
	cap.Size = UDim2.fromOffset(width, 24)
	label.Font = Theme.display
	return cap
end

function Ui.screenGui(name: string, order: number, parent: Instance): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- children always draw above their parent
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = order
	gui.Parent = parent
	return gui
end

return Ui
