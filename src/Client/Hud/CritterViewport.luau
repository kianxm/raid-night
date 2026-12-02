--!strict
--[[
	CritterViewport (owner: ui agent): draws a critter's real model in a ViewportFrame wherever the
	UI shows a critter (hatch reveal, Bag rows, den cards). The server puts a script-free template
	at ReplicatedStorage.CritterTemplates.<speciesId> once a model loads (contracts: "Generated
	critter meshes (F20)"). This module clones it (never parents the original), frames a camera on
	its bounding box and lights it in the night palette.

	  CritterViewport.has(id)               true when a template exists right now
	  CritterViewport.mount(parent, id, o)  -> Handle; always safe to call
	  Handle.container                      Frame sized by the caller; holds the viewport
	  Handle.destroy()                      idempotent; also runs when the container is destroyed

	`o.fallback` is the old art (a disc). With no template it is left alone; when a template shows
	up (now, or later via ChildAdded) the viewport fills in and the fallback fades to a backdrop
	so the tier colour still reads. `o.spin` turns the model slowly (one shared Heartbeat that
	runs only while a spinning viewport is visible; static under Reduce Motion). Display only.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))

local CritterViewport = {}

export type Options = {
	fallback: GuiObject?,
	spin: boolean?,
}

export type Handle = {
	container: Frame,
	destroy: () -> (),
}

local FOV = 30
local SPIN_RADIANS_PER_SECOND = math.rad(40)
local VIEW_DIRECTION = Vector3.new(0.35, 0.25, -1).Unit -- three-quarter view of a model that faces -Z
local BACKDROP_TRANSPARENCY = 0.6

-- Night palette: cool blue ambient, one warm moon-gold key light from above and the side.
local AMBIENT = Color3.fromRGB(150, 160, 205)
local LIGHT = Color3.fromRGB(255, 236, 200)
local LIGHT_DIRECTION = Vector3.new(-0.5, -1, 0.6)

type Live = {
	container: Frame,
	model: Model,
	basePivot: CFrame,
	center: Vector3,
	spin: boolean,
	angle: number,
}

local templates: Folder? = nil
local pending: { [string]: { () -> () } } = {} -- speciesId -> builders waiting for a late template
local spinning: { [Live]: boolean } = {}
local spinConn: RBXScriptConnection? = nil

local function shownInTree(gui: GuiObject): boolean
	local node: Instance? = gui
	while node do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		elseif node:IsA("LayerCollector") then
			return node.Enabled
		end
		node = node.Parent
	end
	return false
end

local function stopSpinIfIdle()
	if next(spinning) == nil and spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
end

local function startSpin()
	if spinConn then
		return
	end
	spinConn = RunService.Heartbeat:Connect(function(dt: number)
		if Theme.reducedMotion() then
			return
		end
		for live in spinning do
			if shownInTree(live.container) then
				live.angle += SPIN_RADIANS_PER_SECOND * dt
				live.model:PivotTo(
					CFrame.new(live.center)
						* CFrame.Angles(0, live.angle, 0)
						* CFrame.new(-live.center)
						* live.basePivot
				)
			end
		end
	end)
end

local function watchTemplates(folder: Folder)
	templates = folder
	folder.ChildAdded:Connect(function(child: Instance)
		local waiting = pending[child.Name]
		if waiting then
			pending[child.Name] = nil
			for _, build in waiting do
				build()
			end
		end
	end)
end

local function findFolder()
	local folder = ReplicatedStorage:FindFirstChild("CritterTemplates")
	if folder and folder:IsA("Folder") then
		watchTemplates(folder)
	else
		local conn: RBXScriptConnection? = nil
		conn = ReplicatedStorage.ChildAdded:Connect(function(child: Instance)
			if child.Name == "CritterTemplates" and child:IsA("Folder") then
				if conn then
					conn:Disconnect()
				end
				watchTemplates(child)
				for id, waiting in pending do -- anything that arrived with the folder
					if child:FindFirstChild(id) then
						pending[id] = nil
						for _, build in waiting do
							build()
						end
					end
				end
			end
		end)
	end
end
findFolder()

local function template(speciesId: string): Model?
	local t = if templates then templates:FindFirstChild(speciesId) else nil
	return if t and t:IsA("Model") then t else nil
end

function CritterViewport.has(speciesId: string): boolean
	return template(speciesId) ~= nil
end

-- Clones `source` into a new ViewportFrame in `container` and frames the camera on it.
local function build(container: Frame, source: Model, spin: boolean): Live
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Model"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.BorderSizePixel = 0
	vp.Ambient = AMBIENT
	vp.LightColor = LIGHT
	vp.LightDirection = LIGHT_DIRECTION
	vp.ZIndex = container.ZIndex
	vp.Active = false

	local model = source:Clone()
	model.Parent = vp
	local boxCf, size = model:GetBoundingBox()
	local center = boxCf.Position
	local half = math.tan(math.rad(FOV / 2))
	local horizontal = math.sqrt(size.X * size.X + size.Z * size.Z) / 2
	-- Headroom: tall ears and tails never touch the frame (fixlist 50).
	local fitV = (size.Y / 2) * 1.3 / half
	local fitH = horizontal * 1.15 / half
	local distance = math.max(fitV, fitH) + horizontal * 0.3

	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.CFrame = CFrame.lookAt(center + VIEW_DIRECTION * distance, center)
	camera.Parent = vp
	vp.CurrentCamera = camera
	vp.Parent = container

	return {
		container = container,
		model = model,
		basePivot = model:GetPivot(),
		center = center,
		spin = spin,
		angle = 0,
	}
end

function CritterViewport.mount(parent: Instance, speciesId: string, options: Options?): Handle
	local opts: Options = options or {}
	local container = Instance.new("Frame")
	container.Name = "CritterViewport"
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Size = UDim2.fromScale(1, 1)
	container.Active = false
	container.Parent = parent

	local live: Live? = nil
	local destroyed = false
	local waitingBuild: (() -> ())? = nil

	local function show()
		if destroyed or live then
			return
		end
		local source = template(speciesId)
		if not source then
			return
		end
		local l = build(container, source, opts.spin == true)
		live = l
		local fallback = opts.fallback
		if fallback and fallback.Parent then
			fallback.BackgroundTransparency = BACKDROP_TRANSPARENCY
		end
		if l.spin then
			spinning[l] = true
			startSpin()
		end
	end

	local function destroy()
		if destroyed then
			return
		end
		destroyed = true
		local l = live
		if l then
			spinning[l] = nil
			stopSpinIfIdle()
		end
		if waitingBuild then
			local list = pending[speciesId]
			if list then
				local i = table.find(list, waitingBuild)
				if i then
					table.remove(list, i)
				end
				if #list == 0 then
					pending[speciesId] = nil
				end
			end
			waitingBuild = nil
		end
		if container.Parent then
			container:Destroy()
		end
	end

	if template(speciesId) then
		show()
	else
		waitingBuild = show
		local list = pending[speciesId]
		if not list then
			list = {}
			pending[speciesId] = list
		end
		table.insert(list :: { () -> () }, show)
	end
	container.Destroying:Connect(destroy)
	return { container = container, destroy = destroy }
end

return CritterViewport
