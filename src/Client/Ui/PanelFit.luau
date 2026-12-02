--!strict
--[[
	PanelFit (owner: ui agent): keeps a centred panel clear of the Roblox touch controls. It reads
	the jump button and thumbstick's real AbsolutePosition / AbsoluteSize (when TouchGui has them)
	each time the panel opens or the screen resizes, and moves and narrows the panel with Scale only.
	Maths: Hud/PanelMath.luau.
]]

local Players = game:GetService("Players")

local Hud = script.Parent.Parent:WaitForChild("Hud")
local PanelMath = require(Hud:WaitForChild("PanelMath"))

local PanelFit = {}

local MARGIN = 10
local MIN_WIDTH = 300

local function controls(): { GuiObject }
	local found: { GuiObject } = {}
	local touch = Players.LocalPlayer:FindFirstChild("PlayerGui")
		and Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui")
	local frame = touch and touch:FindFirstChild("TouchControlFrame")
	if not frame then
		return found
	end
	for _, name in { "JumpButton", "ThumbstickFrame" } do
		local o = frame:FindFirstChild(name)
		if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then
			table.insert(found, o)
		end
	end
	return found
end

-- Call once per panel (anchored at its centre, sized and positioned with Scale). Re-fits on every
-- show and when the screen size changes.
function PanelFit.bind(frame: GuiObject)
	local baseCenter = frame.Position.X.Scale
	local baseWidth = frame.Size.X.Scale
	local function fit()
		local parent = frame.Parent :: any
		if not parent or not (parent:IsA("GuiObject") or parent:IsA("LayerCollector")) then
			return
		end
		local view = parent.AbsoluteSize.X
		local origin: Vector2 = parent.AbsolutePosition
		if view <= 0 then
			return
		end
		local rects: { PanelMath.Rect } = {}
		for _, o in controls() do
			local p = o.AbsolutePosition - origin
			table.insert(rects, { x = p.X, y = p.Y, w = o.AbsoluteSize.X, h = o.AbsoluteSize.Y })
		end
		local half = baseWidth * view / 2
		local top = frame.AbsolutePosition.Y - origin.Y
		local span = PanelMath.fit(
			baseCenter * view - half,
			baseCenter * view + half,
			top,
			top + frame.AbsoluteSize.Y,
			rects,
			MARGIN,
			MIN_WIDTH
		)
		frame.Position = UDim2.new(span.center / view, 0, frame.Position.Y.Scale, frame.Position.Y.Offset)
		frame.Size = UDim2.new(span.width / view, 0, frame.Size.Y.Scale, frame.Size.Y.Offset)
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			fit()
		end
	end)
	local parent = frame.Parent
	if parent then
		(parent :: any):GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			if frame.Visible then
				fit()
			end
		end)
	end
end

return PanelFit
