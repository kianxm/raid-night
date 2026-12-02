--!strict
--[[
	OptInController (owner: ui agent): the experience-notification opt-in prompt. The server
	decides when (PromptNotificationOptIn push, no payload); the client only shows Roblox's own
	prompt and reports what happened (ReportOptInResult { shown, accepted }, fired once per
	push). Inert until the Net entries exist (notifications' P2.7c), and never shown during
	onboarding because the server never sends it then.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net")) :: any

local Client = script.Parent.Parent
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local LogKit = require(Client:WaitForChild("Ui"):WaitForChild("LogKit"))
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))

local PROMPT_WAIT_SECONDS = 120
local SHOW_PAUSE_SECONDS = 1
local MAX_WAIT_SECONDS = 90 -- give up if a raid flag sticks on (fixlist 57)
local player = Players.LocalPlayer

local OptInController = {}

-- The card shown before Roblox's own prompt (D-071 OptIn). Returns the card and its two buttons.
local function buildCard(): (Frame, TextButton, TextButton)
	local gui = Ui.screenGui("OptIn", 8, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local card = LogKit.popup(
		gui,
		"OptInCard",
		Theme.color.info,
		UDim2.fromScale(0.52, 0.8), -- phone 801x413: about 416x330, clear of the left stack and corners
		Vector2.new(520, 340),
		Strings.ribbonAlerts
	)
	local title = Theme.text(card, Theme.type.title + 2, Theme.color.ink)
	title.Text = Strings.optTitle
	title.TextWrapped = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Size = UDim2.new(1, -32, 0, 66)
	title.Position = UDim2.fromOffset(16, 18)
	local body = Theme.bodyText(card, Theme.type.body, Theme.color.inkDim)
	body.Text = Strings.optBody
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Size = UDim2.new(1, -32, 0, 40)
	body.Position = UDim2.fromOffset(16, 90)
	local well = LogKit.well(card, "Example")
	well.Size = UDim2.new(1, -32, 0, 56)
	well.Position = UDim2.fromOffset(16, 136)
	local orb = Theme.orb(well, Theme.size.orb)
	orb.Position = UDim2.fromOffset(10, 14)
	local who = Theme.bodyText(well, Theme.type.caption, Theme.color.inkMute)
	who.Text = Strings.optExample
	who.TextXAlignment = Enum.TextXAlignment.Left
	who.Size = UDim2.new(1, -56, 0, 16)
	who.Position = UDim2.fromOffset(48, 6)
	local line = Theme.bodyText(well, Theme.type.label, Theme.color.ink)
	line.Text = Strings.optExampleBody
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.Size = UDim2.new(1, -56, 0, 22)
	line.Position = UDim2.fromOffset(48, 26)
	local no = LogKit.ghost(card, "No", Strings.optNo, UDim2.new(0.3, 0, 0, Theme.size.tapMin + 8))
	no.AnchorPoint = Vector2.new(0, 1)
	no.Position = UDim2.new(0, 16, 1, -34)
	local yes = Ui.button(card, "Yes", Strings.optYes, Theme.color.glow, UDim2.new(0.7, -40, 0, Theme.size.tapMin + 8))
	yes.AnchorPoint = Vector2.new(1, 1)
	yes.Position = UDim2.new(1, -16, 1, -34)
	local hint = Theme.bodyText(card, Theme.type.caption, Theme.color.inkMute)
	hint.Text = Strings.optNext
	hint.Size = UDim2.new(1, -32, 0, 20)
	hint.Position = UDim2.new(0, 16, 1, -26)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	return card, yes, no
end

local function report(remote: RemoteEvent, shown: boolean, accepted: boolean)
	remote:FireServer({ shown = shown, accepted = accepted })
end

function OptInController.start()
	local pushName = Net.Pushes.PromptNotificationOptIn
	local reportName = Net.Requests.ReportOptInResult
	if type(pushName) ~= "string" or type(reportName) ~= "string" then
		return -- the server side has not landed yet
	end
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local push = remotes:WaitForChild(pushName) :: RemoteEvent
	local reporter = remotes:WaitForChild(reportName) :: RemoteEvent
	local service = game:GetService("ExperienceNotificationService")
	local busy = false
	local card, yes, no = buildCard()
	-- Phone: the card sits right of centre so the left menu stack stays visible.
	card.Position = UDim2.fromScale(0.54, 0.5)
	local function prompt()
		task.spawn(function()
			local okCan, can = pcall(function()
				return service:CanPromptOptInAsync()
			end)
			if not okCan or can ~= true then
				report(reporter, false, false)
				busy = false
				return
			end
			-- Creator Hub: PromptOptIn():() returns nothing; OptInPromptClosed() has no arguments. So
			-- the answer is read after the prompt closes: opted in (or throttled) means the player
			-- can no longer be prompted. A second CanPromptOptInAsync of false counts as accepted.
			local closed = false
			local connection = service.OptInPromptClosed:Connect(function()
				closed = true
			end)
			local okPrompt = pcall(function()
				service:PromptOptIn()
			end)
			local waitUntil = os.clock() + PROMPT_WAIT_SECONDS
			while okPrompt and not closed and os.clock() < waitUntil do
				task.wait(0.25)
			end
			connection:Disconnect()
			local accepted = false
			if okPrompt and closed then
				local okAfter, canAfter = pcall(function()
					return service:CanPromptOptInAsync()
				end)
				accepted = okAfter and canAfter == false
			end
			report(reporter, okPrompt, accepted)
			busy = false
		end)
	end
	-- Never over a raid: while a raid runs or its result card is up, the push waits. It shows
	-- only after both have been clear for a full second.
	local function raidBusy(): boolean
		if player:GetAttribute("RaidHudActive") == true then
			return true
		end
		local hud = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("RaidHud")
		local result = hud and hud:FindFirstChild("RaidResult")
		return result ~= nil and (result :: GuiObject).Visible
	end
	local function showWhenClear()
		task.spawn(function()
			local clearSince: number? = nil
			local startedAt = os.clock()
			while true do
				if os.clock() - startedAt > MAX_WAIT_SECONDS then
					report(reporter, false, false) -- never shown; the server may ask again later
					busy = false
					return
				end
				if raidBusy() then
					clearSince = nil
				elseif clearSince == nil then
					clearSince = os.clock()
				elseif os.clock() - clearSince >= SHOW_PAUSE_SECONDS then
					break
				end
				task.wait(0.1)
			end
			card.Visible = true
			Ui.pop(card)
		end)
	end
	local function decline()
		card.Visible = false
		report(reporter, false, false)
		busy = false
	end
	no.Activated:Connect(decline)
	-- A raid that starts while the card is up takes the screen: the card goes (fixlist 58).
	player:GetAttributeChangedSignal("RaidHudActive"):Connect(function()
		if player:GetAttribute("RaidHudActive") == true and card.Visible then
			decline()
		end
	end)
	PadNav.register(card, decline) -- B = Not now

	yes.Activated:Connect(function()
		card.Visible = false
		prompt()
	end)
	push.OnClientEvent:Connect(function()
		if busy then
			return
		end
		busy = true
		showWhenClear()
	end)
end

return OptInController
