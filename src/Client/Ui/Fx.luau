--!strict
--[[
	Fx (owner: ui agent): reward effects built from UI primitives only (no image assets).
	Every effect checks Theme.reducedMotion() and does nothing when it is on, so callers
	never need their own check. Positions and sizes are Scale of the parent.
]]

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent:WaitForChild("Theme"))

local Fx = {}

-- A burst of small spinning pieces flying out from `origin` (Scale of `parent`). `reach` is the
-- distance in Scale of the parent's height. Pieces remove themselves. No pieces under Reduce Motion.
function Fx.burst(parent: GuiObject, origin: Vector2, colors: { Color3 }, count: number, reach: number)
	if Theme.reducedMotion() then
		return
	end
	local rng = Random.new()
	local aspect = math.max(parent.AbsoluteSize.Y, 1) / math.max(parent.AbsoluteSize.X, 1)
	for i = 1, count do
		local piece = Instance.new("Frame")
		piece.Name = "BurstPiece"
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(origin.X, origin.Y)
		piece.Size = UDim2.fromScale(0.03, 0.03)
		piece.BackgroundColor3 = colors[(i - 1) % #colors + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = rng:NextNumber(0, 90)
		piece.ZIndex = parent.ZIndex + 6
		local ar = Instance.new("UIAspectRatioConstraint")
		ar.AspectRatio = 1
		ar.Parent = piece
		Theme.corner(piece, 3)
		Theme.outline(piece, 1.5)
		piece.Parent = parent
		local angle = (i / count) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dist = reach * rng:NextNumber(0.6, 1)
		local goal = UDim2.fromScale(origin.X + math.cos(angle) * dist * aspect, origin.Y + math.sin(angle) * dist)
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = goal, Rotation = piece.Rotation + rng:NextNumber(-220, 220), BackgroundTransparency = 1 }
		)
		tween.Completed:Once(function()
			piece:Destroy()
		end)
		tween:Play()
	end
end

-- One white disc that grows and fades in 0.25 s. At most one per call; none under Reduce Motion.
function Fx.flash(parent: GuiObject, origin: Vector2, size: number)
	if Theme.reducedMotion() then
		return
	end
	local disc = Instance.new("Frame")
	disc.Name = "Flash"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.fromScale(origin.X, origin.Y)
	disc.Size = UDim2.fromScale(0.05, 0.05)
	disc.BackgroundColor3 = Color3.new(1, 1, 1)
	disc.BackgroundTransparency = 0.2
	disc.BorderSizePixel = 0
	disc.ZIndex = parent.ZIndex + 5
	disc.Active = false
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.Parent = disc
	Theme.corner(disc, 999)
	disc.Parent = parent
	local tween = TweenService:Create(
		disc,
		TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(size, size), BackgroundTransparency = 1 }
	)
	tween.Completed:Once(function()
		disc:Destroy()
	end)
	tween:Play()
end

-- Eight tier-coloured bars rotating slowly behind a reveal. Returns a stop function that removes
-- them. Static (no rotation, still drawn) under Reduce Motion.
function Fx.rays(parent: GuiObject, origin: Vector2, color: Color3, size: number): () -> ()
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(origin.X, origin.Y)
	holder.Size = UDim2.fromScale(size, size)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.ZIndex = parent.ZIndex + 1
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.AspectRatio = 1
	ar.Parent = holder
	for i = 0, 7 do
		local bar = Instance.new("Frame")
		bar.Name = "Ray"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Position = UDim2.fromScale(0.5, 0.5)
		bar.Size = UDim2.fromScale(1, 0.07)
		bar.Rotation = i * 22.5
		bar.BackgroundColor3 = color
		bar.BackgroundTransparency = 0.55
		bar.BorderSizePixel = 0
		bar.ZIndex = holder.ZIndex
		Theme.corner(bar, 999)
		bar.Parent = holder
	end
	holder.Parent = parent
	local spin: Tween? = nil
	if not Theme.reducedMotion() then
		spin = TweenService:Create(
			holder,
			TweenInfo.new(8, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
			{ Rotation = 360 }
		)
		if spin then
			spin:Play()
		end
	end
	return function()
		if spin then
			spin:Cancel()
		end
		holder:Destroy()
	end
end

-- Count a label up from `from` to `to` through `format`. Jumps straight to the end under Reduce Motion.
function Fx.countUp(label: TextLabel, from: number, to: number, format: (number) -> string, seconds: number?)
	if Theme.reducedMotion() or from == to then
		label.Text = format(to)
		return
	end
	local value = Instance.new("NumberValue")
	value.Value = from
	local conn = value:GetPropertyChangedSignal("Value"):Connect(function()
		label.Text = format(math.floor(value.Value + 0.5))
	end)
	local tween = TweenService:Create(
		value,
		TweenInfo.new(seconds or 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = to }
	)
	tween.Completed:Once(function()
		conn:Disconnect()
		label.Text = format(to)
		value:Destroy()
	end)
	tween:Play()
end

-- A UIScale pop (1 -> 1.12 -> 1) on `target`. Nothing under Reduce Motion.
function Fx.pop(target: GuiObject)
	if Theme.reducedMotion() then
		return
	end
	local scale = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = target
	local up = TweenService:Create(
		scale,
		TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Scale = 1.12 }
	)
	up.Completed:Once(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end)
	up:Play()
end

-- A "+N" label that rises from `origin` and fades. Under Reduce Motion it stays still for 1 s.
function Fx.floatText(parent: GuiObject, origin: Vector2, text: string, color: Color3)
	local label = Theme.text(parent, Theme.type.number, color)
	label.Name = "FloatText"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(origin.X, origin.Y)
	label.Size = UDim2.fromScale(0.3, 0.12)
	label.Text = text
	label.TextColor3 = color
	Theme.textStroke(label, 3.5) -- white or bright text over any backdrop needs a dark outline
	label.ZIndex = parent.ZIndex + 8
	label.Active = false
	if Theme.reducedMotion() then
		task.delay(1, function()
			label:Destroy()
		end)
		return
	end
	local tween = TweenService:Create(
		label,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(origin.X, origin.Y - 0.08), TextTransparency = 1 }
	)
	tween.Completed:Once(function()
		label:Destroy()
	end)
	tween:Play()
end

return Fx
