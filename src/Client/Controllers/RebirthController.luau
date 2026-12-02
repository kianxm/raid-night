--!strict
--[[
	RebirthController (owner: ui agent, F25): the Rebirth button in the Den panel, its confirm card
	and the short celebration. The button shows only while the server's DenState says canRebirth.
	One Confirm sends Net.Requests.Rebirth once, with no arguments (the server owns the rules and
	the numbers; the card only prints what DenChanged says). A refusal shows the server's reason.
	Gamepad: the card is a PadNav panel, so the selection lands on its first button and B closes it.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Economy = require(Shared:WaitForChild("Economy")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local RebirthMath = require(Client:WaitForChild("Hud"):WaitForChild("RebirthMath"))
local Fx = require(Client:WaitForChild("Ui"):WaitForChild("Fx"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local Audio = require(Client:WaitForChild("Sound"):WaitForChild("Audio"))
local Request = require(Client:WaitForChild("Request"))
local DenController = require(script.Parent:WaitForChild("DenController")) :: any
local MenuController = require(script.Parent:WaitForChild("MenuController")) :: any
local Theme = Ui.theme

local RebirthController = {}

local gui: ScreenGui? = nil
local scrim: Frame
local card: Frame
local statusLabel: TextLabel
local glowLabel: TextLabel
local confirmButton: TextButton
local celebration: Frame
local celebrationSub: TextLabel
local celebrationToken = 0
local waiting = false

local function step(): number
	return Economy.rebirthMultiplier(1) - 1
end

local function closeCard()
	if waiting then
		return -- the server is answering; closing now would hide the result
	end
	card.Visible = false
	scrim.Visible = false
end

local function line(parent: Instance, order: number, text: string, color: Color3, height: number, head: boolean)
	local l = Ui.label(
		parent,
		if head then Ui.DISPLAY else Ui.BODY,
		if head then Theme.type.label else Theme.type.body,
		color
	)
	l.LayoutOrder = order
	l.Size = UDim2.new(1, -8, 0, height)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Text = text
	l.ZIndex = 10
	return l
end

local function celebrate(toText: string)
	celebrationToken += 1
	local mine = celebrationToken
	-- The Den panel (its "Spots 1/6" header) would sit behind the banner: close it.
	MenuController.close()
	celebrationSub.Text = Strings.format(Strings.rebirthDoneSub, { to = toText })
	celebration.Visible = true
	Ui.pop(celebration)
	Fx.pop(celebration)
	Fx.burst(celebration, Vector2.new(0.5, 0.5), { Theme.color.gold, Theme.color.go, Theme.color.glow }, 14, 0.55)
	Audio.play("uiClick")
	task.delay(6, function()
		if mine == celebrationToken then
			celebration.Visible = false
		end
	end)
end

local function build()
	gui = Ui.screenGui("Rebirth", 6, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local root = gui :: ScreenGui
	scrim = Theme.scrim(root, "Scrim")
	scrim.Visible = false
	scrim.ZIndex = 7
	scrim.Active = true -- taps on the dimmed den do nothing while the card is up

	local body: ScrollingFrame
	local close: TextButton
	card, body, close = Ui.modal(root, "RebirthCard", Strings.rebirthTitle, Theme.color.raid)
	card.Position = UDim2.fromScale(0.5, 0.5)
	close.Activated:Connect(closeCard)
	PadNav.register(card, closeCard)

	-- The words sit in the body (three short blocks, no scrolling at phone size); the two buttons
	-- are pinned under it. The scroll cue was sized for the full body, so drop it.
	body.Size = UDim2.new(1, -20, 1, -64 - 60)
	local cue = card:FindFirstChild("ScrollCue")
	if cue then
		cue:Destroy()
	end
	body.ScrollingEnabled = true -- only matters if an error line pushes the words down
	card.Size = UDim2.fromScale(card.Size.X.Scale, 0.94)
	local list = body:FindFirstChildOfClass("UIListLayout")
	if list then
		list.Padding = UDim.new(0, 2)
	end
	local function block(head: string, headColor: Color3, lines: { string }): string
		return `<font color="#{headColor:ToHex()}">{head}</font>\n- ` .. table.concat(lines, "\n- ")
	end
	-- Reassure first: what you keep, then what you get, then what starts over.
	local keep = line(
		body,
		1,
		block(Strings.rebirthKeepHead, Theme.color.go, { Strings.rebirthKeep1 }),
		Theme.color.ink,
		40,
		false
	)
	glowLabel = line(body, 2, "", Theme.color.ink, 58, false)
	local lose = line(
		body,
		3,
		block(Strings.rebirthResetHead, Theme.color.revenge, {
			Strings.rebirthReset1,
			Strings.format(Strings.rebirthReset2, { pads = tostring(Economy.padCount(1)) }),
		}),
		Theme.color.ink,
		78,
		false
	)
	statusLabel = line(body, 0, "", Theme.color.revenge, 22, true)
	statusLabel.Visible = false
	lose.RichText, keep.RichText, glowLabel.RichText = true, true, true

	local actions = Instance.new("Frame")
	actions.Name = "Actions"
	actions.BackgroundTransparency = 1
	actions.AnchorPoint = Vector2.new(0, 1)
	actions.Position = UDim2.new(0, 10, 1, -8)
	actions.Size = UDim2.new(1, -20, 0, 52)
	actions.ZIndex = 9
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = actions
	actions.Parent = card
	local cancel = Ui.button(actions, "Cancel", Strings.rebirthCancel, Theme.color.info, UDim2.new(0.4, -4, 1, 0))
	cancel.LayoutOrder = 1
	confirmButton = Ui.button(actions, "Confirm", Strings.rebirthConfirm, Theme.color.go, UDim2.new(0.6, -4, 1, 0))
	confirmButton.LayoutOrder = 2
	cancel.Activated:Connect(closeCard)

	confirmButton.Activated:Connect(function()
		if waiting then
			return -- a second tap while the first is in flight is the same request
		end
		local state = DenController.getState()
		local _, toText = RebirthMath.glowLine(state or {}, step())
		waiting = true
		statusLabel.Text = ""
		statusLabel.Visible = false
		Ui.setButton(confirmButton, Strings.rebirthWorking, Theme.color.go, false)
		Request.invoke(Net.Requests.Rebirth, function(ok, result, reason)
			waiting = false
			Ui.setButton(confirmButton, Strings.rebirthConfirm, Theme.color.go, true)
			if ok and result == true then
				closeCard()
				celebrate(toText)
			else
				statusLabel.Text = if type(reason) == "string" and reason ~= "" then reason else Strings.rebirthFailed
				statusLabel.Visible = true
			end
		end)
	end)

	-- Celebration: a banner above the middle; stays 6 s or until tapped.
	celebration = Ui.panel(root, "Celebration", UDim2.fromScale(0.56, 0.5), UDim2.fromScale(0.58, 0.45))
	celebration.AnchorPoint = Vector2.new(0.5, 0.5)
	celebration.Visible = false
	celebration.ZIndex = 20
	local head = Ui.label(celebration, Theme.reward, Theme.type.heroNumber, Theme.color.gold)
	head.Size = UDim2.new(1, -16, 0.3, 0)
	head.Position = UDim2.fromOffset(8, 6)
	head.Text = Strings.rebirthDone
	head.ZIndex = 21
	celebrationSub = Ui.label(celebration, Ui.BODY, Theme.type.body, Theme.color.ink)
	celebrationSub.Size = UDim2.new(1, -24, 0.4, 0)
	celebrationSub.Position = UDim2.new(0, 12, 0.34, 0)
	celebrationSub.TextWrapped = true
	celebrationSub.ZIndex = 21
	local tap = Ui.label(celebration, Ui.BODY, Theme.type.caption, Theme.color.inkMute)
	tap.Size = UDim2.new(1, -16, 0.14, 0)
	tap.Position = UDim2.new(0, 8, 0.82, 0)
	tap.Text = Strings.rebirthTap
	tap.ZIndex = 21
	local dismiss = Instance.new("TextButton")
	dismiss.Name = "Dismiss"
	dismiss.BackgroundTransparency = 1
	dismiss.Text = ""
	dismiss.Size = UDim2.fromScale(1, 1)
	dismiss.ZIndex = 22
	dismiss.Parent = celebration
	dismiss.Activated:Connect(function()
		Audio.play("uiClick") -- raw full-card tap target, so it plays its own press sound
		celebrationToken += 1
		celebration.Visible = false
	end)
end

local function openCard()
	local state = DenController.getState()
	if not RebirthMath.visible(state) then
		return
	end
	local _, to = RebirthMath.glowLine(state, step())
	glowLabel.Text = `<font color="#{Theme.color.gold:ToHex()}">{Strings.rebirthGainHead}</font>\n- `
		.. Strings.format(Strings.rebirthGain1, { to = to })
		.. "\n- "
		.. Strings.rebirthGain2
	statusLabel.Text = ""
	statusLabel.Visible = false
	scrim.Visible = true
	card.Visible = true
	Ui.pop(card)
	Audio.play("uiClick")
end

-- Adds the Rebirth button to the top of the Den panel body. Returns an update(state) that shows or
-- hides it; call it from the panel's refresh.
function RebirthController.attach(body: Instance): (any) -> ()
	local row = Instance.new("Frame")
	row.Name = "RebirthRow"
	row.LayoutOrder = -1
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -8, 0, 96)
	row.Visible = false
	row.ZIndex = 9
	row.Parent = body
	local button = Ui.button(row, "RebirthButton", Strings.rebirthButton, Theme.color.raid, UDim2.fromScale(1, 1))
	button.Size = UDim2.new(1, 0, 0, 52)
	local why = Ui.label(row, Ui.BODY, Theme.type.body, Theme.color.gold)
	why.Name = "Why"
	why.Size = UDim2.new(1, 0, 0, 34)
	why.Position = UDim2.fromOffset(0, 58)
	why.TextWrapped = true
	why.Text = Strings.format(Strings.rebirthWhy, { pct = tostring(math.floor(step() * 100 + 0.5)) .. "%" })
	why.ZIndex = 10
	button.Activated:Connect(openCard)
	return function(state: any)
		row.Visible = RebirthMath.visible(state)
		if not row.Visible and card and card.Visible and not waiting then
			closeCard() -- the server says it no longer applies (for example just after a rebirth)
		end
	end
end

function RebirthController.start()
	build()
end

return RebirthController
