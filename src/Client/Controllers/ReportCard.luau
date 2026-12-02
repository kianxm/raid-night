--!strict
--[[
	ReportCard (owner: ui agent): the small card the Raid Log's Report button opens (F19).

	The game stores nothing and sends no report. The card names the player by @username and says
	where Roblox's own Report lives. Block (only for a player in this server) is Roblox's own
	prompt: SetCore("PromptBlockPlayer"). Three versions: InServer, Offline, Unknown (see
	Hud/ReportMath). Required by RaidLogController; not a started controller.
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent
local Hud = Client:WaitForChild("Hud")
local Raid = Client:WaitForChild("Raid")
local Strings = require(Hud:WaitForChild("Strings"))
local HudLayout = require(Hud:WaitForChild("HudLayout"))
local ReportMath = require(Hud:WaitForChild("ReportMath"))
local RaidMath = require(Raid:WaitForChild("RaidMath"))
local RaidApi = require(Raid:WaitForChild("RaidApi"))
local Ui = require(Raid:WaitForChild("Ui"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local LogKit = require(Client:WaitForChild("Ui"):WaitForChild("LogKit"))
local PanelFit = require(Client:WaitForChild("Ui"):WaitForChild("PanelFit"))

local C = Theme.color
local AVATAR = 48

local ReportCard = {}

local card: Frame? = nil
local content: Frame? = nil
local current: {
	entry: any,
	name: string?, -- nil = the name is not known
	canRevenge: () -> boolean,
	onBack: () -> (),
	blockFailed: boolean,
	retrying: boolean,
}? =
	nil
local suppressBack = false

local function inputMode(): ReportMath.Mode
	if UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and not Theme.touchEnabled() then
		return "gamepad"
	end
	local layout = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled())
	return if layout == "desktop" then "desktop" else "touch"
end

local function finish(reopen: boolean)
	local box = card
	local state = current
	if not box or not state then
		return
	end
	current = nil
	suppressBack = not reopen
	box.Visible = false
	suppressBack = false
	if reopen then
		state.onBack()
	end
end

local refresh: () -> ()

local function line(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local l = Theme.bodyText(parent, size, color)
	l.Text = text
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	return l
end

local function onBlock()
	local state = current
	if not state then
		return
	end
	local other = Players:GetPlayerByUserId(state.entry.otherUserId)
	if not other then
		refresh() -- they left: the card swaps to the Offline copy
		return
	end
	local ok = pcall(StarterGui.SetCore, StarterGui, "PromptBlockPlayer", other)
	if ok then
		finish(true)
	else
		state.blockFailed = true
		refresh()
	end
end

function refresh()
	local box, holder, state = card, content, current
	if not box or not holder or not state then
		return
	end
	for _, child in holder:GetChildren() do
		child:Destroy()
	end
	local shownName = state.name
	local nameKnown = shownName ~= nil
	local inServer = nameKnown and Players:GetPlayerByUserId(state.entry.otherUserId) ~= nil
	local variant = ReportMath.variant(inServer, nameKnown)
	local plain = shownName or Strings.raiderFallback
	local vars = { name = plain }

	local avatar = LogKit.avatar(holder, plain, C.line, AVATAR)
	avatar.Position = UDim2.fromOffset(16, 26)
	local who = Theme.text(holder, Theme.type.title, C.ink)
	who.Name = "Who"
	who.Text = if shownName then "@" .. shownName else Strings.raiderFallback
	who.TextXAlignment = Enum.TextXAlignment.Left
	who.Size = UDim2.new(1, -140, 0, 28)
	who.Position = UDim2.fromOffset(16 + AVATAR + 10, 24)
	local when = Theme.bodyText(holder, Theme.type.caption, C.inkMute)
	when.Name = "When"
	when.Text = Strings.format(Strings.logAgo, { time = RaidMath.ago(workspace:GetServerTimeNow() - state.entry.at) })
	when.TextXAlignment = Enum.TextXAlignment.Left
	when.Size = UDim2.new(1, -140, 0, 18)
	when.Position = UDim2.fromOffset(16 + AVATAR + 10, 54)

	local lines: { string } = {}
	local canBlock = false
	if variant == "InServer" then
		table.insert(lines, Strings.format((Strings :: any)[ReportMath.stepKey(inputMode())], vars))
		if state.blockFailed then
			table.insert(lines, Strings.format(Strings.reportBlockFallback, vars))
		else
			canBlock = true
			table.insert(lines, Strings.reportBlockLine)
			if ReportMath.showRevengeLine(variant, state.canRevenge()) then
				table.insert(lines, Strings.reportBlockEndsRevenge)
			end
		end
	elseif variant == "Offline" then
		table.insert(lines, Strings.format(Strings.reportOfflineHow, vars))
		table.insert(lines, Strings.reportOfflineBlock)
	else
		table.insert(lines, if state.retrying then Strings.reportLoading else Strings.reportUnknown)
		if not state.retrying then
			table.insert(lines, Strings.reportOfflineBlock)
		end
	end

	-- The key fact (the game sends nothing) is the last paragraph of the body, so no gap opens before it.
	table.insert(lines, Strings.reportFooter)
	local body = line(holder, table.concat(lines, "\n"), Theme.type.body, C.ink)
	body.Name = "Body"
	body.Size = UDim2.new(1, -32, 1, -88 - 72)
	body.Position = UDim2.fromOffset(16, 88)

	local done = Ui.button(holder, "Done", Strings.reportDone, C.go, UDim2.fromOffset(112, 48))
	done.AnchorPoint = Vector2.new(1, 1)
	done.Position = UDim2.new(1, -16, 1, -12)
	done.Activated:Connect(function()
		finish(true)
	end)
	if canBlock then
		local block = LogKit.ghost(holder, "Block", Strings.reportBlock, UDim2.fromOffset(96, Theme.size.tapMin))
		block.AnchorPoint = Vector2.new(1, 1)
		block.Position = UDim2.new(1, -16 - 112 - 10, 1, -14)
		block.Activated:Connect(onBlock)
	end
end

-- Build once on the RaidLog ScreenGui. Hidden until opened.
function ReportCard.build(gui: ScreenGui)
	local box =
		LogKit.popup(gui, "ReportCard", C.line, UDim2.fromScale(0.64, 0.74), Vector2.new(520, 360), Strings.reportTitle)
	box.Position = UDim2.fromScale(0.58, 0.5) -- keeps the left stack clear, like the log
	PadNav.register(box, nil, true)
	PanelFit.bind(box)
	local holder = Instance.new("Frame")
	holder.Name = "Content"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = box
	local x = LogKit.closeX(box)
	x.Activated:Connect(function()
		finish(true)
	end)
	-- Done, the X, Esc and pad B all land here when the card is hidden by someone else.
	box:GetPropertyChangedSignal("Visible"):Connect(function()
		if not box.Visible and current then
			-- Hidden because another panel opened over it: do not bring the log back on top of that one.
			finish(not suppressBack and not PadNav.anyOpenExcept(box))
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape and box.Visible then
			task.defer(finish, true) -- after the log's own Esc handler has seen the log hidden
		end
	end)
	-- The raider arrives or leaves while the card is open: swap the version in place.
	local function changed()
		if current then
			task.defer(refresh)
		end
	end
	Players.PlayerAdded:Connect(changed)
	Players.PlayerRemoving:Connect(changed)
	card, content = box, holder
end

-- `name` nil = not known: the card asks again once and swaps to the Offline or InServer copy.
function ReportCard.open(entry: any, name: string?, canRevenge: () -> boolean, onBack: () -> ())
	local box = card
	if not box then
		return
	end
	local state = {
		entry = entry,
		name = name,
		canRevenge = canRevenge,
		onBack = onBack,
		blockFailed = false,
		retrying = name == nil,
	}
	current = state
	if name == nil then
		task.spawn(function()
			local found = RaidApi.retryName(entry.otherUserId)
			if current == state then
				state.name = found
				state.retrying = false
				refresh()
			end
		end)
	end
	refresh()
	box.Visible = true
	Ui.pop(box)
end

-- reopenLog false: the log is not wanted back (menu opened, raid started, log re-rendered).
function ReportCard.close(reopenLog: boolean)
	finish(reopenLog)
end

-- Re-draw the open card (a revenge window closed while it was showing).
function ReportCard.refresh()
	if current then
		refresh()
	end
end

function ReportCard.isOpen(): boolean
	return current ~= nil
end

return ReportCard
