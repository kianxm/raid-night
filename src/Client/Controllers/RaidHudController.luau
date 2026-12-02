--!strict
--[[
	RaidHudController (owner: ui agent)

	In-raid HUD, shown from RaidApi.raidStarted until the raid ends: a 3-minute countdown (from
	the server's endsAt, read against workspace:GetServerTimeNow()), what you are carrying, and
	an arrow to the escape gate. When the raid ends it shows the outcome card.

	Layout (landscape phone): timer, goal line and arrow stacked top-center under the Roblox top bar,
	clear of the Glow panel (top-left), the menu stack and the action column (right).
	Display only: the server owns the timer, the gate and the outcome.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CritterCatalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CritterCatalog")) :: any

local Hud = script.Parent.Parent:WaitForChild("Hud")
local Raid = script.Parent.Parent:WaitForChild("Raid")
local Strings = require(Hud:WaitForChild("Strings"))
local RaidApi = require(Raid:WaitForChild("RaidApi"))
local RaidMath = require(Raid:WaitForChild("RaidMath"))
local Ui = require(Raid:WaitForChild("Ui"))
local HudLayout = require(Hud:WaitForChild("HudLayout"))

local Theme = Ui.theme
local PadNav = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("PadNav"))
local C = Theme.color
local URGENT_SECONDS = 30
local RESULT_SECONDS = 15 -- the card has buttons now, so it waits for a tap

local RaidHudController = {}

local player = Players.LocalPlayer

function RaidHudController.start()
	local desktop = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled()) == "desktop"
	local gui = Ui.screenGui("RaidHud", 2, player:WaitForChild("PlayerGui"))

	-- Timer pill, top-center (RaidHud.dc.html): the clock in a night pill, urgent red under 30 s.
	local timerPanel = Theme.panel(gui, "RaidTimer", UDim2.fromOffset(120, 44), UDim2.new(0.5, 0, 0, Theme.space.s2))
	timerPanel.AnchorPoint = Vector2.new(0.5, 0)
	timerPanel.Visible = false
	local clock = Theme.text(timerPanel, Theme.type.number, C.glow)
	clock.Size = UDim2.new(1, -Theme.space.s3, 1, -Theme.space.s1)
	clock.Position = UDim2.fromOffset(Theme.space.s2, 2)

	-- Carried critter / objective line, under the timer.
	local carryChip, carryLine = Theme.chip(gui, "RaidCarry", "", C.panelRaised, C.ink)
	carryChip.AnchorPoint = Vector2.new(0.5, 0)
	carryChip.Size = UDim2.new(0.5, 0, 0, 28)
	local carryCap = Instance.new("UISizeConstraint")
	carryCap.MaxSize = Vector2.new(if desktop then 480 else 420, 28)
	carryCap.Parent = carryChip
	carryChip.Position = UDim2.new(0.5, 0, 0, 56)
	carryChip.Visible = false

	-- Arrow: a round chip whose caret rotates to point at the gate (top-right).
	local arrowChip = Theme.panel(gui, "GateArrow", UDim2.fromOffset(92, 84), UDim2.new(0.5, 0, 0, 92))
	arrowChip.AnchorPoint = Vector2.new(0.5, 0)
	arrowChip.Visible = false
	-- Drawn arrow (Theme icon, points right): rotated as a whole so it never renders as a glyph.
	local arrow = Instance.new("Frame")
	arrow.Name = "Arrow"
	arrow.BackgroundTransparency = 1
	arrow.Size = UDim2.fromOffset(52, 52)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.new(0.5, 0, 0, 32)
	arrow.Parent = arrowChip
	local arrowGo = Theme.icon("arrow", arrow, C.go)
	local arrowDim = Theme.icon("arrow", arrow, C.glow)
	arrowDim.Visible = false
	local dist = Theme.bodyText(arrowChip, Theme.type.label, C.go)
	dist.Size = UDim2.new(1, -8, 0, 18)
	dist.Position = UDim2.fromOffset(4, 62)

	-- Outcome card (RaidEscaped / RaidCaught): popup with a ribbon in the outcome's accent.
	local result = Theme.panel(gui, "RaidResult", UDim2.fromOffset(300, 110), UDim2.fromScale(0.5, 0.3))
	result.AnchorPoint = Vector2.new(0.5, 0.5)
	result.Visible = false
	local resultRim = result:FindFirstChildOfClass("UIStroke") :: UIStroke
	resultRim.Thickness = Theme.stroke.heavy
	local ribbon, ribbonText = Theme.chip(result, "Ribbon", "", C.go, C.onAccent)
	ribbon.AnchorPoint = Vector2.new(0.5, 0.5)
	ribbon.Position = UDim2.fromScale(0.5, 0)
	ribbon.Size = UDim2.fromOffset(150, 26)
	local resultTitle = Theme.text(result, Theme.type.title, C.ink)
	resultTitle.Size = UDim2.new(1, -16, 0, 36)
	resultTitle.Position = UDim2.fromOffset(8, 22)
	local resultSub = Theme.text(result, Theme.type.numberSm + 10, C.go)
	resultSub.Size = UDim2.new(1, -16, 0, 34)
	resultSub.Position = UDim2.fromOffset(8, 62)
	resultSub.Size = UDim2.new(1, -16, 0, 30)
	resultSub.TextColor3 = C.ink
	local resultStats = Theme.bodyText(result, Theme.type.body, C.go)
	resultStats.Size = UDim2.new(1, -16, 0, 22)
	resultStats.Position = UDim2.fromOffset(8, 94)
	resultStats.Visible = false

	-- Buttons: primary on the right (Enter on PC), "My den" on the left (Esc on PC).
	local function cardButton(name: string, text: string, fill: Color3, hint: string)
		local b = Theme.button(result, name, text, fill, UDim2.new(0.5, -12, 0, Theme.size.tapMin))
		b.AnchorPoint = Vector2.new(0, 1)
		if desktop then
			local cap = Ui.keycap(b, hint)
			cap.AnchorPoint = Vector2.new(1, 0.5)
			cap.Position = UDim2.new(1, -Theme.space.s2, 0.5, 0)
		end
		return b
	end
	local denButton = cardButton("Den", Strings.raidMyDen, C.panelRaised, "Esc")
	local denTitle = denButton:FindFirstChild("Title") :: TextLabel
	denTitle.TextColor3 = C.ink
	local againButton = cardButton("Again", Strings.raidAgain, C.lock, "Enter")
	local backButton = cardButton("Back", Strings.raidBackToDen, C.go, "Enter")
	-- "Find it in Critters" is a button too (fixlist 23): opens the Critters screen.
	local bagButton = cardButton("Bag", Strings.menuBag, C.info, "")
	bagButton.Visible = false

	local onboarding: any = nil
	-- The first-minutes hint pill sits where the timer and result title are: it steps aside for
	-- the whole raid and while the result card is up.
	local function blockHint(on: boolean)
		if onboarding == nil then
			onboarding = require(script.Parent:WaitForChild("OnboardingController"))
		end
		onboarding.setBlocked("raid", on)
	end
	local primary: (() -> ())? = nil
	PadNav.register(result, function()
		if primary then
			primary()
		end
	end)
	local keyConn: RBXScriptConnection? = nil
	local function hideResult()
		result.Visible = false
		blockHint(false)
		primary = nil
		if keyConn then
			keyConn:Disconnect()
			keyConn = nil
		end
	end
	local function openAgain()
		hideResult()
		local portalController = require(script.Parent:WaitForChild("RaidPortalController")) :: any
		portalController.open()
	end
	local lastLeft = 0
	local lastStuds: number? = nil

	local lastRevenge = false -- the raid that just ended was a revenge raid
	local active: { raidId: string, endsAt: number, gate: Vector3?, critters: number, isRevenge: boolean }? = nil
	local conn: RBXScriptConnection? = nil
	local resultToken = 0

	local function stop()
		active = nil
		if conn then
			conn:Disconnect()
			conn = nil
		end
		timerPanel.Visible = false
		carryChip.Visible = false
		arrowChip.Visible = false
		player:SetAttribute("RaidHudActive", nil)
	end

	-- Nearest critter still lying on a pad in the pocket (anchored parts named "Critter").
	local function nearestCritter(from: Vector3): Vector3?
		local best: Vector3? = nil
		local bestD = math.huge
		for _, model in workspace:GetChildren() do
			if model:IsA("Model") and string.find(model.Name, "^Pocket%d") then
				for _, part in model:GetChildren() do
					if part:IsA("BasePart") and part.Name == "Critter" and part.Anchored then
						local d = (part.Position - from).Magnitude
						if d < bestD then
							bestD = d
							best = part.Position
						end
					end
				end
			end
		end
		return best
	end

	local function tick()
		local raid = active
		if not raid then
			return
		end
		local left = raid.endsAt - workspace:GetServerTimeNow()
		lastLeft = math.max(left, 0)
		clock.Text = RaidMath.clock(left)
		clock.TextColor3 = if left <= URGENT_SECONDS then C.revenge else C.glow

		local carrying = player:GetAttribute("CarryingSpecies")
		local species = if type(carrying) == "string" and carrying ~= "" then CritterCatalog.get(carrying) else nil
		carryLine.Text = if species
			then Strings.format(Strings.raidCarryingGo, { name = species.name })
			elseif raid.isRevenge then Strings.raidRevengeGrab
			elseif raid.critters == 1 then Strings.raidCritterOne
			elseif raid.critters > 1 then Strings.format(Strings.raidCritters, { n = tostring(raid.critters) })
			else Strings.raidFindCritter
		arrowGo.Visible = species ~= nil
		arrowDim.Visible = species == nil

		local gate = raid.gate
		local camera = workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if gate and camera and root and root:IsA("BasePart") then
			arrowChip.Visible = true
			local look = camera.CFrame.LookVector
			-- Empty-handed: point at the nearest critter; carrying: at the gate.
			local target = gate
			local text = Strings.gate
			if not species then
				local critter = nearestCritter(root.Position)
				if critter then
					target = critter
					text = Strings.critterDist
				end
			end
			-- The icon points right at 0 degrees; arrowDegrees is 0 = straight ahead (up).
			arrow.Rotation = RaidMath.arrowDegrees(look, root.Position, target) - 90
			local flat = Vector3.new(target.X, 0, target.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)
			dist.Text = Strings.format(text, { dist = tostring(math.floor(flat.Magnitude)) })
			lastStuds = (Vector3.new(gate.X, 0, gate.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
		else
			arrowChip.Visible = false
		end

		-- Mock mode has no server to end the raid; the real server pushes RaidEnded.
		if left <= 0 and RaidApi.USE_MOCK then
			local id = raid.raidId
			stop()
			RaidApi.mockEnd(id, species ~= nil)
		end
	end

	backButton.Activated:Connect(function()
		hideResult()
	end)
	denButton.Activated:Connect(function()
		hideResult()
	end)
	bagButton.Activated:Connect(function()
		local Menu = require(script.Parent:WaitForChild("MenuController")) :: any
		hideResult()
		Menu.show("Bag")
	end)
	againButton.Activated:Connect(function()
		openAgain()
	end)

	RaidApi.raidStarted:Connect(
		function(raidId: string, _target: number, endsAt: number, gate: Vector3?, critters: number, isRevenge: boolean)
			stop()
			hideResult()
			-- endsAt is server time; tick() compares it against workspace:GetServerTimeNow().
			lastRevenge = isRevenge
			active = { raidId = raidId, endsAt = endsAt, gate = gate, critters = critters, isRevenge = isRevenge }
			timerPanel.Visible = true
			carryChip.Visible = true
			player:SetAttribute("RaidHudActive", true)
			blockHint(true)
			conn = RunService.Heartbeat:Connect(tick)
			tick()
		end
	)

	RaidApi.raidEnded:Connect(function(payload: any)
		stop()
		-- The tutorial steal has its own FIRST STEAL moment (OnboardingController).
		if payload.raidId == "tutorial" then
			return
		end
		local escaped = payload.escaped == true
		local species = if type(payload.speciesId) == "string" then CritterCatalog.get(payload.speciesId) else nil
		local key = RaidMath.outcomeKey(payload.reason, escaped)
		-- payload.pending is optional (added by the raid agent's contract change); nil means not pending.
		local pending = not escaped and payload.reason == "Escaped" and payload.pending == true
		if pending then
			resultTitle.Text = if species
				then Strings.format(Strings.raidPendingNamed, { name = species.name })
				else Strings.raidPending
		elseif escaped then
			resultTitle.Text = if species
				then Strings.format(Strings.raidEscaped, { name = species.name })
				elseif type(payload.glow) == "number" and payload.glow > 0 then Strings.raidGlowOnly
				else Strings.raidEscapedNone
		else
			resultTitle.Text = (Strings :: any)[key]
		end
		local good = escaped or pending
		local accent = if good then C.go else C.lock
		resultTitle.TextColor3 = C.ink
		resultRim.Color = C.night900
		ribbon.BackgroundColor3 = accent
		ribbonText.Text = Theme.upper(
			if pending
				then Strings.raidPending
				elseif escaped then Strings.raidEscapedRibbon
				elseif payload.reason == "Timeout" then Strings.raidRibbonTime
				elseif payload.reason == "Retreat" or payload.reason == "Left" then Strings.raidRibbonLeft
				elseif payload.reason == "Error" or payload.reason == "Escaped" then Strings.raidRibbonEnded
				else Strings.raidCaught
		)
		-- Plain words: where the critter went, then how much Glow.
		local glow = if type(payload.glow) == "number" and payload.glow > 0 then payload.glow else 0
		local glowText = tostring(math.floor(glow))
		local subText, statsText = "", ""
		if pending then
			subText = if species
				then Strings.format(Strings.raidInDen, { name = species.name })
				else Strings.raidLandSoon
			statsText = if glow > 0 then Strings.format(Strings.raidGlowPlain, { n = glowText }) else ""
		elseif escaped then
			subText = if species then Strings.format(Strings.raidInDen, { name = species.name }) else ""
			statsText = if glow > 0
				then Strings.format(
					if species then Strings.raidGlowPlain else Strings.raidGlowOnlyLine,
					{ n = glowText }
				)
				else ""
		elseif payload.reason == "Left" then
			subText = Strings.raidLeftWhy
		elseif payload.reason == "Escaped" then
			subText = Strings.raidNothingMoved
		elseif lastStuds ~= nil then
			-- Caught or out of time: what the client already saw (distance to the gate, the clock).
			subText = Strings.caughtGotTo
				.. " "
				.. Strings.format(Strings.caughtDist, { n = tostring(math.floor(lastStuds :: number)) })
				.. "  |  "
				.. Strings.caughtTimeLeft
				.. " "
				.. RaidMath.clock(lastLeft)
		end
		if lastRevenge then
			statsText = if statsText ~= ""
				then statsText .. " · " .. Strings.raidRevengeUsed
				else Strings.raidRevengeUsed
		end
		resultSub.Text = subText
		resultStats.Text = statsText
		local hasSub = subText ~= ""
		local showStats = statsText ~= ""
		resultSub.Visible = hasSub
		resultStats.Visible = showStats
		-- Buttons: escaped / on its way gets "Back to my den"; anything else gets My den + Raid again.
		backButton.Visible = good
		denButton.Visible = not good
		againButton.Visible = not good
		local withBag = good and species ~= nil
		bagButton.Visible = withBag
		bagButton.AnchorPoint = Vector2.new(0, 1)
		bagButton.Position = UDim2.new(0, Theme.space.s2, 1, -Theme.space.s2)
		bagButton.Size = UDim2.new(0.5, -12, 0, Theme.size.tapMin)
		backButton.AnchorPoint = if withBag then Vector2.new(1, 1) else Vector2.new(0.5, 1)
		backButton.Position = if withBag
			then UDim2.new(1, -Theme.space.s2, 1, -Theme.space.s2)
			else UDim2.new(0.5, 0, 1, -Theme.space.s2)
		backButton.Size = if withBag
			then UDim2.new(0.5, -12, 0, Theme.size.tapMin)
			else UDim2.new(1, -Theme.space.s4, 0, Theme.size.tapMin)
		denButton.Position = UDim2.new(0, Theme.space.s2, 1, -Theme.space.s2)
		againButton.AnchorPoint = Vector2.new(1, 1)
		againButton.Position = UDim2.new(1, -Theme.space.s2, 1, -Theme.space.s2)
		resultSub.Position = UDim2.fromOffset(8, 62)
		resultStats.Position = UDim2.fromOffset(8, 62 + (if hasSub then 32 else 0))
		local subH = (if hasSub then 32 else 0) + (if showStats then 26 else 0)
		result.Size = UDim2.fromOffset(if desktop then 520 else 340, 100 + subH + Theme.size.tapMin)
		result.Visible = true
		blockHint(true)
		resultToken += 1
		local token = resultToken
		task.delay(RESULT_SECONDS, function()
			if token == resultToken then
				hideResult()
			end
		end)
		primary = if good then hideResult else openAgain
		if desktop and not keyConn then
			keyConn = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
				if processed then
					return
				end
				if input.KeyCode == Enum.KeyCode.Return and primary then
					primary()
				elseif input.KeyCode == Enum.KeyCode.Escape then
					hideResult()
				end
			end)
		end
	end)
end

return RaidHudController
