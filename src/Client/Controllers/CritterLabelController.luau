--!strict
--[[
	CritterLabelController (owner: ui agent): thins out and shrinks the name tags over den critters. The server
	puts a NameTag BillboardGui on every critter; at 30 critters they pile up. Four times a second
	only the nearest few (LabelMath) stay enabled. Client-only and cosmetic: the server never reads
	or sets `Enabled`, and nothing is requested.
]]

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local HudLayout = require(Client:WaitForChild("Hud"):WaitForChild("HudLayout"))
local LabelMath = require(Client:WaitForChild("Hud"):WaitForChild("LabelMath"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))

local TICK = 0.25
local PAD = 6 -- px of air kept around the HUD and the shop sign

local CritterLabelController = {}

local models: { [Model]: boolean } = {}

local function consider(d: Instance)
	if d:IsA("Model") and d.Name == "Critter" and d.Parent ~= nil and d.Parent.Name == "Critters" then
		models[d] = true
	end
end

-- Restyles the server's tag once: white stroked text on a dark pill, tier word in its tier colour,
-- fixed pixel size, lifted so the taller pill sits above the model.
local function style(tag: BillboardGui)
	if tag:GetAttribute("Styled") then
		return
	end
	tag:SetAttribute("Styled", true)
	tag.StudsOffset += Vector3.new(0, LabelMath.LIFT, 0)
	local label = tag:FindFirstChildOfClass("TextLabel")
	if not label then
		return
	end
	local tier = LabelMath.tierOf(label.Text)
	local tierColor = if tier then (Theme.color.tier :: any)[tier] else nil
	if tierColor then
		label.RichText = true
		label.Text = LabelMath.richText(label.Text, (tierColor :: Color3):ToHex())
	end
	label.TextScaled = false
	label.TextSize = LabelMath.TEXT_SIZE
	label.Font = Theme.body
	label.TextColor3 = Theme.color.ink
	label.TextStrokeTransparency = 1
	label.BackgroundColor3 = Color3.fromHex("1B1530")
	label.BackgroundTransparency = 0.25
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label
	Theme.textStroke(label, 2)
end

-- Screen rects (gui pixels) a name tag must not sit on: the left menu stack, the Glow pill and the
-- 3D SHOP sign / stall button (fixlist 49). Display only.
local function blockedRects(camera: Camera): ({ HudLayout.Cell }, Vector2, Vector2)
	local rects: { HudLayout.Cell } = {}
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local menu = if playerGui then playerGui:FindFirstChild("Menu") else nil
	local hud = if playerGui then playerGui:FindFirstChild("Hud") else nil
	if not (menu and menu:IsA("ScreenGui")) then
		return rects, Vector2.zero, Vector2.zero
	end
	local view, vp = menu.AbsoluteSize, camera.ViewportSize
	local origin = menu.AbsolutePosition
	local function add(o: Instance?)
		if o and o:IsA("GuiObject") and o.Visible then
			local p, s = o.AbsolutePosition - origin, o.AbsoluteSize
			table.insert(rects, { x = p.X - PAD, y = p.Y - PAD, w = s.X + 2 * PAD, h = s.Y + 2 * PAD })
		end
	end
	add(menu:FindFirstChild("Strip"))
	add(hud and hud:FindFirstChild("GlowPill"))
	-- Bounding screen rect of a world box (the stall front with its painted SHOP sign), in menu pixels.
	local function addBox(cf: CFrame, size: Vector3)
		local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
		for ix = -1, 1, 2 do
			for iy = -1, 1, 2 do
				for iz = -1, 1, 2 do
					local at = camera:WorldToViewportPoint(cf:PointToWorldSpace(size * 0.5 * Vector3.new(ix, iy, iz)))
					if at.Z <= 0 then
						return -- a corner behind the camera: the stall is not in view
					end
					minX, maxX = math.min(minX, at.X), math.max(maxX, at.X)
					minY, maxY = math.min(minY, at.Y), math.max(maxY, at.Y)
				end
			end
		end
		local ox, oy = (vp.X - view.X) / 2, vp.Y - view.Y
		table.insert(
			rects,
			{ x = minX - ox - PAD, y = minY - oy - PAD, w = maxX - minX + 2 * PAD, h = maxY - minY + 2 * PAD }
		)
	end
	for _, name in { "ShopStallBadge", "ShopPromptButton" } do
		local g = if playerGui then playerGui:FindFirstChild(name) else nil
		local adornee = if g and g:IsA("BillboardGui") then g.Adornee else nil
		local stall = if adornee and adornee:IsA("Attachment") then adornee.Parent else adornee
		if g and g:IsA("BillboardGui") and g.Enabled and stall and stall:IsA("BasePart") then
			-- the 3D sign on the stall itself
			addBox(stall.CFrame, stall.Size)
			-- the floating badge / button: a studs-sized badge scales with distance, the button is pixels
			local centre = adornee and (if adornee:IsA("Attachment") then adornee.WorldPosition else stall.Position)
				or stall.Position
			local at = camera:WorldToViewportPoint(centre + g.StudsOffsetWorldSpace)
			if at.Z > 0 then
				local w, h = 150, 56
				if g.Size.X.Scale > 0 then
					local ppu = vp.Y / (2 * at.Z * math.tan(math.rad(camera.FieldOfView) / 2))
					w, h = g.Size.X.Scale * ppu, g.Size.Y.Scale * ppu
				end
				local cx, cy = at.X - (vp.X - view.X) / 2, at.Y - (vp.Y - view.Y)
				table.insert(rects, { x = cx - w / 2 - PAD, y = cy - h / 2 - PAD, w = w + 2 * PAD, h = h + 2 * PAD })
			end
		end
	end
	return rects, view, vp
end

function CritterLabelController.start()
	for _, d in workspace:GetDescendants() do
		consider(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Model") and d.Name == "Critter" then
			task.defer(consider, d) -- parenting can land a frame after the add
		end
	end)
	workspace.DescendantRemoving:Connect(function(d)
		if d:IsA("Model") then
			models[d] = nil
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			local camera = workspace.CurrentCamera
			-- Near the player (their root), not the camera: the camera sits behind and above.
			local character = Players.LocalPlayer.Character
			local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local origin: Vector3? = if hrp and hrp:IsA("BasePart")
				then hrp.Position
				elseif camera then camera.CFrame.Position
				else nil
			if origin then
				local tags: { BillboardGui } = {}
				local distances: { number } = {}
				for model in models do
					local root = model.PrimaryPart
					local tag = if root then root:FindFirstChild("NameTag") else nil
					if root and tag and tag:IsA("BillboardGui") then
						table.insert(tags, tag)
						table.insert(distances, (root.Position - origin).Magnitude)
					end
				end
				local show = LabelMath.visible(distances, LabelMath.MAX_SHOWN, LabelMath.MAX_DISTANCE)
				local tagSize = UDim2.fromOffset(LabelMath.TAG_WIDTH, LabelMath.TAG_HEIGHT)
				-- A tag that would draw on the HUD or the SHOP sign stays off (the critter is still there).
				local rects, view, vp = {}, Vector2.zero, Vector2.zero
				if camera then
					rects, view, vp = blockedRects(camera)
				end
				for i, tag in tags do
					-- the server leaves Adornee unset: the tag draws at its parent part
					local anchor: Instance? = tag.Adornee or tag.Parent
					if show[i] and camera and #rects > 0 and anchor and anchor:IsA("BasePart") then
						local at = camera:WorldToViewportPoint(anchor.Position + tag.StudsOffset)
						local cx, cy = at.X - (vp.X - view.X) / 2, at.Y - (vp.Y - view.Y)
						local rect: HudLayout.Cell = {
							x = cx - LabelMath.TAG_WIDTH / 2,
							y = cy - LabelMath.TAG_HEIGHT / 2,
							w = LabelMath.TAG_WIDTH,
							h = LabelMath.TAG_HEIGHT,
						}
						for _, r in rects do
							if HudLayout.overlaps(rect, r) then
								show[i] = false
								break
							end
						end
					end
					style(tag)
					if tag.Size ~= tagSize then
						tag.Size = tagSize
					end
					if tag.Enabled ~= show[i] then
						tag.Enabled = show[i]
					end
				end
			end
		end
	end)
end

return CritterLabelController
