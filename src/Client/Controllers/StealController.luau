--!strict
--[[
	StealController (owner: ui agent): the on-screen Steal hold button for touch.
	ProximityPrompt billboards are small, move with the world and may not be tappable on a phone,
	so on touch the HUD shows its own big Steal button in the right action column whenever the
	engine says a StealPrompt is in reach. Holding it drives the SAME prompt with InputHoldBegin /
	InputHoldEnd, so the server's PromptButtonHoldBegan handler (RaidService / TutorialDen) times
	the hold and decides the grab exactly as it does for a keyboard F hold. The button shows the
	hold as a filling bar. It sends no price, amount or result of its own.
	The default billboard for these prompts is switched to Custom here so the two never stack.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings")) :: any
local StealMath = require(Client:WaitForChild("Hud"):WaitForChild("StealMath"))
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))

local StealController = {}

local PROMPT_NAME = "StealPrompt"

-- Prompts the engine shows right now (in reach). Tracked at module level so the onboarding hint
-- can ask "is the Steal button showing?" on every input, not only on touch.
local shownPrompts: { [ProximityPrompt]: boolean } = {}

-- The hold in progress (keyboard F, mouse or the touch button), shared with the centre bar.
local holdSince: number? = nil
local holdPrompt: ProximityPrompt? = nil
local barHooked: { [ProximityPrompt]: boolean } = {}
-- A hold that outlives its prompt's duration by this long is dead (the release was lost): reset it.
local STALE_SECONDS = 1.5
-- Set by attach(): ends the touch/mouse hold (bar, InputHoldEnd, button fill) for any reason.
local endTouchHold: (() -> boolean)? = nil

-- Every way a hold can stop without the prompt telling us: finger or mouse released anywhere,
-- the F/E key released, the window losing focus, or the engine cancelling the touch.
local function resetAllHolds()
	holdSince = nil
	if endTouchHold then
		endTouchHold()
	end
end
UserInputService.InputEnded:Connect(function(input: InputObject)
	local t = input.UserInputType
	if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
		-- Only a hold made with the on-screen button; a held F key is not ended by a stray click.
		if endTouchHold and endTouchHold() then
			holdSince = nil
		end
	elseif t == Enum.UserInputType.Keyboard then
		local prompt = holdPrompt
		if prompt and input.KeyCode == prompt.KeyboardKeyCode then
			holdSince = nil
		end
	end
end)
UserInputService.TouchEnded:Connect(resetAllHolds)
UserInputService.WindowFocusReleased:Connect(resetAllHolds)

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == PROMPT_NAME then
		shownPrompts[prompt] = true
		if not barHooked[prompt] then
			barHooked[prompt] = true
			prompt.PromptButtonHoldBegan:Connect(function()
				holdSince, holdPrompt = os.clock(), prompt
			end)
			prompt.PromptButtonHoldEnded:Connect(function()
				if holdPrompt == prompt then
					holdSince = nil
				end
			end)
			prompt.Triggered:Connect(function()
				if holdPrompt == prompt then
					holdSince = nil
				end
			end)
		end
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	shownPrompts[prompt] = nil
	if holdPrompt == prompt then
		holdSince = nil
	end
end)

-- A wide bar in the middle of the screen (clear of both bottom corners and the top left) that
-- fills while a steal is held, for every input. It reads only the prompt's own hold time.
local barMounted = false
local function mountBar()
	if barMounted then
		return
	end
	barMounted = true
	local gui = Ui.screenGui("StealHold", 3, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local holder = Instance.new("Frame")
	holder.Name = "HoldBar"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.66)
	holder.Size = UDim2.fromScale(0.36, 0.09)
	holder.BackgroundColor3 = Theme.color.panelSunken
	holder.BorderSizePixel = 0
	holder.Visible = false
	Theme.scaleCorner(holder, 0.5)
	Theme.border(holder, "panel", Theme.color.raid)
	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(0, 30)
	limit.MaxSize = Vector2.new(420, 64)
	limit.Parent = holder
	holder.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BorderSizePixel = 0
	Theme.scaleCorner(fill, 0.5)
	Theme.gradient(fill, "raid")
	fill.Parent = holder
	local label = Theme.text(holder, Theme.type.buttonText, Theme.color.ink)
	label.Name = "Label"
	label.Text = Strings.stealHolding
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.Position = UDim2.fromScale(0.05, 0.1)
	label.ZIndex = 3
	RunService.Heartbeat:Connect(function()
		local prompt = holdPrompt
		local started = holdSince
		if started and prompt and os.clock() - started > prompt.HoldDuration + STALE_SECONDS then
			resetAllHolds()
			started = nil
		end
		if not started or not prompt or not prompt.Parent then
			holder.Visible = false
			return
		end
		holder.Visible = true
		fill.Size = UDim2.fromScale(StealMath.progress(os.clock() - started, prompt.HoldDuration), 1)
	end)
end

-- True while a StealPrompt is in reach and enabled and the player is not already carrying
-- (exactly when the touch Steal button shows).
function StealController.inReach(): boolean
	local carrying = Players.LocalPlayer:GetAttribute("CarryingUid")
	if type(carrying) == "string" and carrying ~= "" then
		return false
	end
	for prompt in shownPrompts do
		if prompt.Enabled and prompt.Parent then
			return true
		end
	end
	return false
end

local function promptPosition(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return nil
end

-- `button` is the column's Steal button, `fill` the wash over its face, `sub` its caption line and
-- `bar` the optional thin bar along its bottom edge; both fill left to right while holding.
function StealController.attach(button: TextButton, fill: Frame, sub: TextLabel, bar: Frame?)
	local shown: { [ProximityPrompt]: boolean } = {}
	local hooked: { [ProximityPrompt]: boolean } = {}
	mountBar()
	local active: ProximityPrompt? = nil
	local holdStart: number? = nil
	local heldConn: RBXScriptConnection? = nil
	button.Visible = false

	local function hookPrompt(prompt: ProximityPrompt)
		if prompt.Name ~= PROMPT_NAME or hooked[prompt] then
			return
		end
		hooked[prompt] = true
		prompt.Style = Enum.ProximityPromptStyle.Custom
	end
	for _, d in workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			hookPrompt(d)
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			hookPrompt(d)
		end
	end)

	local function endHold()
		if heldConn then
			heldConn:Disconnect()
			heldConn = nil
		end
		local prompt = active
		active, holdStart = nil, nil
		holdSince = nil
		if prompt then
			pcall(prompt.InputHoldEnd, prompt)
		end
		fill.Size = UDim2.fromScale(0, 1)
		if bar then
			bar.Size = UDim2.fromScale(0, 1)
		end
	end

	endTouchHold = function(): boolean
		if active then
			endHold()
			return true
		end
		return false
	end

	-- The nearest shown, enabled StealPrompt in reach of the character.
	local function pick(): ProximityPrompt?
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local list: { ProximityPrompt } = {}
		local candidates: { StealMath.Candidate } = {}
		for prompt in shown do
			local pos = promptPosition(prompt)
			if prompt.Enabled and prompt.Parent and pos then
				table.insert(list, prompt)
				local distance = if root and root:IsA("BasePart") then (pos - root.Position).Magnitude else 0
				table.insert(candidates, { distance = distance })
			end
		end
		local index = StealMath.nearest(candidates)
		return if index then list[index] else nil
	end

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		if prompt.Name ~= PROMPT_NAME then
			return
		end
		shown[prompt] = true
		if not prompt:GetAttribute("StealUiHooked") then
			prompt:SetAttribute("StealUiHooked", true)
			prompt.Triggered:Connect(function()
				if active == prompt then
					endHold()
				end
			end)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		shown[prompt] = nil
	end)

	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseButton1
		then
			return
		end
		if active then
			endHold() -- the last release was lost: finish that hold so this one starts clean
		end
		local prompt = pick()
		if not prompt then
			return
		end
		active, holdStart = prompt, os.clock()
		holdSince, holdPrompt = holdStart, prompt
		pcall(prompt.InputHoldBegin, prompt)
		heldConn = input.Changed:Connect(function()
			if
				input.UserInputState == Enum.UserInputState.End
				or input.UserInputState == Enum.UserInputState.Cancel
			then
				endHold()
			end
		end)
	end)

	-- The finger or mouse slides off the button while held: that is a cancel too.
	button.MouseLeave:Connect(function()
		if active and not Theme.touchEnabled() then
			endHold()
		end
	end)

	RunService.Heartbeat:Connect(function()
		local stale = active ~= nil
			and holdStart ~= nil
			and os.clock() - holdStart > active.HoldDuration + STALE_SECONDS
		if active and (stale or not shown[active] or not active.Enabled or not button.Visible) then
			endHold()
		end
		-- Nothing to grab while already carrying a critter (the server refuses a second grab).
		local carrying = Players.LocalPlayer:GetAttribute("CarryingUid")
		local prompt = if active == nil and type(carrying) == "string" and carrying ~= "" then nil else active or pick()
		button.Visible = prompt ~= nil
		if prompt then
			local elapsed = if holdStart then os.clock() - holdStart else nil
			local progress = StealMath.progress(elapsed, prompt.HoldDuration)
			fill.Size = UDim2.fromScale(progress, 1)
			if bar then
				bar.Size = UDim2.fromScale(progress, 1)
			end
			local left = StealMath.remaining(elapsed, prompt.HoldDuration)
			sub.Text = if left then `{Strings.stealHolding} {string.format("%.1f", left)}s` else Strings.stealHold
		end
	end)
end

return StealController
