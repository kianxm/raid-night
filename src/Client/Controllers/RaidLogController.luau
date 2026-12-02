--!strict
--[[
	RaidLogController (owner: ui agent)

	The raid log is the primary re-engagement surface (notifications only reach some players).
	On login it opens first if anything happened while away: who raided you, what they took, a
	Replay button, a Report button and a Revenge button while the revenge window is open. A small
	"Log" button reopens it any time (phone); on PC a compact "Recent raids" panel sits top-right
	and opens the full log. Display only: Revenge just requests StartRaid; the server decides.
	Look: D-071 AwayLog / DeskAwayLog.

	"While away" = Incoming entries newer than the player attribute RaidLogSeenAt (server-written,
	handoff to data). Until it exists we fall back to the last 24 hours.

	TODO (Phase 3): replay viewer, clip export
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any

local Client = script.Parent.Parent
local Hud = Client:WaitForChild("Hud")
local Raid = Client:WaitForChild("Raid")
local Strings = require(Hud:WaitForChild("Strings"))
local HudLayout = require(Hud:WaitForChild("HudLayout"))
local RaidApi = require(Raid:WaitForChild("RaidApi"))
local RaidMath = require(Raid:WaitForChild("RaidMath"))
local Ui = require(Raid:WaitForChild("Ui"))
local Theme = require(Client:WaitForChild("Ui"):WaitForChild("Theme"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local Audio = require(Client:WaitForChild("Sound"):WaitForChild("Audio"))
local LogKit = require(Client:WaitForChild("Ui"):WaitForChild("LogKit"))
local PanelFit = require(Client:WaitForChild("Ui"):WaitForChild("PanelFit"))
local RevengeController = require(script.Parent:WaitForChild("RevengeController")) :: any
local ReportCard = require(script.Parent:WaitForChild("ReportCard"))

local C = Theme.color
local DESKTOP = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled()) == "desktop"
local ROW_HEIGHT = 68
local AVATAR = 44
local FEED_ROWS = 4
local FALLBACK_WINDOW = 24 * 3600

local RaidLogController = {}

local player = Players.LocalPlayer
local panel: Frame
local titleLabel: TextLabel
local subLabel: TextLabel
local scroll: ScrollingFrame
local logButton: TextButton?
local feed: Frame?
local feedRows: Frame?
local latest: { any } = {}
local badgeSetter: ((number) -> ())? = nil
local rendering = 0
local focusing = false -- an OpenRevenge launch owns the screen: the while-away panel stays out of its way
local closedTokens: { [string]: string } = {} -- revengeRaidId -> "Taken" | "Expired" (this session)
local rowClosers: { [string]: (string) -> () } = {} -- live rows by raidId
local seenIds: { [string]: boolean } = {} -- entries already shown in an opened log (no New pill again)
local NOTE_HEIGHT = 22 -- the "Free . past their shield" line under a live Revenge row
local PILL_WIDTH = 124 -- "Revenge taken" must fit whole at phone size

local function critterName(speciesId: string?): string
	local species = if speciesId then CritterCatalog.get(speciesId) else nil
	return if species then species.name else "?"
end

local function summary(entry: any, name: string): string
	if entry.direction == "Incoming" then
		if not entry.escaped then
			return Strings.format(Strings.logHeld, { name = name })
		end
		local vars = { name = name, critter = critterName(entry.speciesId), n = tostring(math.floor(entry.glow)) }
		return Strings.format(if entry.glow > 0 then Strings.logTookGlow else Strings.logTookFrom, vars)
	end
	if entry.escaped then
		return Strings.format(Strings.logYouTook, { name = name, critter = critterName(entry.speciesId) })
	end
	return Strings.format(Strings.logYouFailed, { name = name })
end

local function lostToRaider(entry: any): boolean
	return entry.direction == "Incoming" and entry.escaped == true
end

local function rowTint(entry: any): Color3
	if entry.direction ~= "Incoming" then
		return C.night900
	end
	return if entry.escaped then C.revenge else C.lock
end

-- A spent or expired revenge: plain dim text, no fill or outline, so it never reads as a button.
local function deadPill(row: Instance, how: string): TextLabel
	local l = Theme.bodyText(row, Theme.type.label, C.inkMute)
	l.Name = "RevengeClosed"
	l.Text = if how == "Taken" then Strings.revengeTaken else Strings.revengeExpiredPill
	l.Size = UDim2.fromOffset(PILL_WIDTH, 28)
	return l
end

local function addRow(entry: any, name: string, order: number, now: number, isNew: boolean)
	local tint = rowTint(entry)
	local liveRevenge = lostToRaider(entry)
		and RaidMath.revengeOpen(entry.at, now, Config.Revenge.windowSeconds)
		and closedTokens[entry.raidId] == nil
	local row = Instance.new("Frame")
	row.Name = "Entry" .. order
	row:SetAttribute("RaidId", entry.raidId)
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -6, 0, ROW_HEIGHT + (if liveRevenge then NOTE_HEIGHT else 0))
	row.BackgroundColor3 = C.panelRaised
	row.BorderSizePixel = 0
	Theme.corner(row, Theme.radius.lg)
	Theme.outline(row, Theme.stroke.normal, tint)
	row.Parent = scroll

	local avatar = LogKit.avatar(row, name, if tint == C.night900 then C.line else tint, AVATAR)
	avatar.AnchorPoint = Vector2.new(0, 0.5)
	avatar.Position = UDim2.fromOffset(Theme.space.s2, ROW_HEIGHT / 2)

	local canRevenge = liveRevenge
	local closedHow: string? = if lostToRaider(entry) then closedTokens[entry.raidId] else nil
	local late = lostToRaider(entry) and not canRevenge and closedHow == nil
	local held = entry.direction == "Incoming" and not entry.escaped

	-- Right side, placed right to left: action (Revenge / Held), Report, Replay.
	local x = -Theme.space.s2
	local function place(b: GuiObject, width: number)
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.new(1, x, 0, ROW_HEIGHT / 2)
		x -= width + Theme.space.s2
	end

	if canRevenge or late then
		-- Revenge is the primary action on the row: bigger and louder than Replay / Report.
		local size = UDim2.fromOffset(if canRevenge then 116 else 92, if canRevenge then 48 else Theme.size.tapMin)
		local b = if canRevenge
			then Ui.button(row, "Revenge", Strings.revenge, C.revenge, size)
			else LogKit.ghost(row, "Revenge", Strings.revenge, size)
		place(b, if canRevenge then 116 else 92)
		if canRevenge then
			-- Swap the live button for a dead pill the moment the token is spent or has run out.
			local bx = b.Position
			local function closeRow(how: string)
				if b.Parent == nil then
					return
				end
				b:Destroy()
				local pill = deadPill(row, how)
				pill.AnchorPoint = Vector2.new(1, 0.5)
				pill.Position = bx
				local note = row:FindFirstChild("RevengeNote")
				if note then
					note:Destroy()
				end
				local new = row:FindFirstChild("New") -- nothing left to act on: the marker goes too
				if new then
					new:Destroy()
				end
				row.Size = UDim2.new(1, -6, 0, ROW_HEIGHT)
			end
			rowClosers[entry.raidId] = closeRow
			local left = Config.Revenge.windowSeconds - (now - entry.at)
			task.delay(math.max(left, 0) + 0.5, function()
				if rowClosers[entry.raidId] == closeRow then
					closeRow("Expired")
				end
			end)
		end
		b.Activated:Connect(function()
			if late then
				RevengeController.showClosed(entry.otherUserId)
				return
			end
			task.spawn(function()
				-- raiderOnline lives on the revenge row of GetRaidTargets (cached in RaidApi).
				local online = false
				for _, target in RaidApi.getTargets() do
					if target.revengeRaidId == entry.raidId then
						online = target.raiderOnline == true
					end
				end
				panel.Visible = false
				RevengeController.begin(entry.otherUserId, entry.raidId, online)
			end)
		end)
	elseif closedHow then
		local pill = deadPill(row, closedHow)
		place(pill, PILL_WIDTH)
	elseif held then
		local pill = Theme.chip(row, "Held", Strings.logHeldPill, C.lock, C.onAccent)
		pill.Size = UDim2.fromOffset(64, 28)
		place(pill, 64)
	end

	-- Small neutral flag button (GDD raid log row): flag over the word, unlike the text-only Replay.
	local report = Theme.iconButton(row, "Report", Strings.report, C.line, "flag", UDim2.fromOffset(60, 52))
	place(report, 60)
	report.Activated:Connect(function()
		panel.Visible = false
		local function revengeLive(): boolean
			return lostToRaider(entry)
				and RaidMath.revengeOpen(entry.at, workspace:GetServerTimeNow(), Config.Revenge.windowSeconds)
				and closedTokens[entry.raidId] == nil
		end
		ReportCard.open(entry, RaidApi.knownName(entry.otherUserId), revengeLive, function()
			panel.Visible = true
		end)
	end)

	local replay = LogKit.ghost(row, "Replay", Strings.replay, UDim2.fromOffset(72, Theme.size.tapMin))
	place(replay, 72)
	replay.Activated:Connect(function()
		task.spawn(function()
			if RaidApi.getReplay(entry.raidId) == nil then
				LogKit.setLabel(replay, Strings.replayNone)
				task.wait(2)
				LogKit.setLabel(replay, Strings.replay)
			end
		end)
	end)

	if isNew and not (closedHow or seenIds[entry.raidId]) then
		local tag = Theme.chip(row, "New", Strings.logNew, Theme.token.danger.bottom, C.onAccent)
		tag.AnchorPoint = Vector2.new(0, 0)
		tag.Position = UDim2.fromOffset(-4, -6)
		tag.Size = UDim2.fromOffset(44, 20)
		tag.ZIndex = row.ZIndex + 8
	end

	local textLeft = AVATAR + Theme.space.s2 * 2
	local main = Instance.new("Frame")
	main.Name = "Main"
	main.BackgroundTransparency = 1
	main.Position = UDim2.fromOffset(textLeft, 0)
	main.Size = UDim2.new(1, -(textLeft - x + Theme.space.s2), 0, ROW_HEIGHT)
	main.Parent = row

	-- Fixed size, two lines: the last word ("Glow") is never clipped (fixlist 43).
	local text = Theme.bodyText(main, Theme.type.label, C.ink)
	text.TextScaled = false
	text.TextSize = 14
	text.Text = summary(entry, name)
	text.TextWrapped = true
	text.TextYAlignment = Enum.TextYAlignment.Top
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Size = UDim2.new(1, 0, 0, 46)
	text.Position = UDim2.fromOffset(0, 1)

	local caption = Strings.format(Strings.logAgo, { time = RaidMath.ago(now - entry.at) })
	if canRevenge then
		local left = Config.Revenge.windowSeconds - (now - entry.at)
		caption ..= " · " .. Strings.format(Strings.logRevengeOpen, { time = RaidMath.ago(left) })
	elseif held then
		caption ..= " · " .. Strings.logHeldPill
	elseif entry.direction == "Incoming" and not entry.speciesId then
		caption ..= " · " .. Strings.logNoLoss
	end
	local when = Ui.label(main, Ui.BODY, Theme.type.caption, C.inkMute)
	when.Text = caption
	when.TextXAlignment = Enum.TextXAlignment.Left
	when.Size = UDim2.new(1, 0, 0, 18)
	when.Position = UDim2.fromOffset(0, 47)

	if canRevenge then
		local note = Theme.bodyText(row, Theme.type.caption, C.gold)
		note.Name = "RevengeNote"
		note.Text = Strings.revengeRowNote
		note.TextXAlignment = Enum.TextXAlignment.Left
		note.Size = UDim2.new(1, -Theme.space.s2 * 2 - 8, 0, NOTE_HEIGHT - 4)
		note.Position = UDim2.fromOffset(Theme.space.s2 + 8, ROW_HEIGHT - 4)
	end
end

-- PC panel, top-right: the latest few entries from the data the log already fetched.
local feedHasRows = false
local helpLabel: TextLabel? = nil -- the Report/Replay footer: only shown with rows
local function renderFeed()
	local box, rows = feed, feedRows
	if not box or not rows then
		return
	end
	for _, child in rows:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local now = workspace:GetServerTimeNow()
	local shown = 0
	for i, entry in latest do
		if shown >= FEED_ROWS then
			break
		end
		local line = Ui.label(rows, Ui.BODY, Theme.type.label, if lostToRaider(entry) then C.revenge else C.inkDim)
		line.Name = "Feed" .. i
		line.LayoutOrder = i
		line.Size = UDim2.new(1, 0, 0, 22)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextTruncate = Enum.TextTruncate.AtEnd
		line.Text = `{RaidMath.ago(now - entry.at)}  {summary(entry, RaidApi.nameFor(entry.otherUserId))}`
		shown += 1
	end
	feedHasRows = shown > 0
	box.Visible = feedHasRows and not PadNav.anyOpen()
	box.Size = UDim2.fromOffset(250, 38 + shown * 24)
end

local function render(entries: { any }, title: string, away: number?)
	rendering += 1
	ReportCard.close(false)
	rowClosers = {}
	local seenAt = player:GetAttribute("RaidLogSeenAt") -- keeps its load-time value all session
	local token = rendering
	titleLabel.Text = if title == Strings.logTitleAll then "" else title -- the ribbon is that heading
	subLabel.Text = if away then Strings.format(Strings.logAway, { time = RaidMath.ago(away) }) else ""
	for _, child in scroll:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if helpLabel then
		helpLabel.Visible = #entries > 0
	end
	if #entries == 0 then
		local empty = Ui.label(scroll, Ui.BODY, 18, C.inkDim)
		empty.Text = Strings.logEmpty
		empty.Size = UDim2.new(1, 0, 0, 40)
		return
	end
	local now = workspace:GetServerTimeNow()
	for i, entry in entries do
		local name = RaidApi.nameFor(entry.otherUserId)
		if token ~= rendering then
			return
		end
		local isNew = type(seenAt) == "number" and entry.direction == "Incoming" and entry.at > seenAt
		addRow(entry, name, i, now, isNew)
	end
	for _, entry in entries do
		seenIds[entry.raidId] = true -- on screen now; a later render does not call it New again
	end
end

-- RaidLogSeenAt is written by the server a moment after join (0 = never opened). Wait briefly
-- for it so "while you were away" is exact; fall back to the last day if it never arrives.
local function waitSeenAt(): number?
	if type(player:GetAttribute("RaidLogSeenAt")) ~= "number" then
		local arrived = false
		local conn = player:GetAttributeChangedSignal("RaidLogSeenAt"):Connect(function()
			arrived = true
		end)
		local deadline = os.clock() + 5
		while not arrived and os.clock() < deadline do
			task.wait(0.1)
		end
		conn:Disconnect()
	end
	local seenAt = player:GetAttribute("RaidLogSeenAt")
	return if type(seenAt) == "number" then seenAt else nil
end

-- Incoming raids newer than the last time the player saw the log, and how long they were away.
local function unseen(entries: { any }): ({ any }, number?)
	local seenAt = waitSeenAt()
	local now = workspace:GetServerTimeNow()
	local since = if seenAt then seenAt else now - FALLBACK_WINDOW
	local out = {}
	for _, entry in entries do
		if entry.direction == "Incoming" and entry.at > since then
			table.insert(out, entry)
		end
	end
	return out, if seenAt and seenAt > 0 then now - seenAt else nil
end

-- The server answers nil until the profile has loaded; retry with backoff (about 40 s in all).
-- One fetch runs at a time: every other caller waits for its answer, so taps never stack loops.
local fetchWaiters: { thread }? = nil
local fetchMark = false

local function fetchLog(markSeen: boolean): { any }?
	if markSeen then
		fetchMark = true -- a caller that wants it marked seen upgrades the running fetch
	end
	local waiters = fetchWaiters
	if waiters then
		table.insert(waiters, coroutine.running())
		return coroutine.yield()
	end
	fetchWaiters = {}
	fetchMark = markSeen
	local result: { any }? = nil
	local delay = 0.25
	for _ = 1, 12 do
		local sent = fetchMark
		result = RaidApi.getRaidLog(sent)
		if result then
			if fetchMark and not sent then
				result = RaidApi.getRaidLog(true) or result
			end
			break
		end
		task.wait(delay)
		delay = math.min(delay * 1.6, 5)
	end
	local waiting = fetchWaiters :: { thread }
	fetchWaiters = nil
	fetchMark = false
	for _, thread in waiting do
		task.spawn(thread, result)
	end
	return result
end

-- The log never opens over a menu screen (Shop, Den ...): close that first.
local menuHost: any = nil
local function showPanel()
	if menuHost then
		menuHost.close()
	end
	panel.Visible = true
	Ui.pop(panel)
end

local function openLog(onlyUnseen: boolean)
	task.spawn(function()
		-- The login fetch is a background look: it never marks the log seen. Tapping the button does.
		local fetched = fetchLog(not onlyUnseen)
		if not fetched then
			return
		end
		latest = fetched
		renderFeed()
		if badgeSetter and not onlyUnseen then
			badgeSetter(0) -- the whole log is on screen now
		end
		local shown: { any } = latest
		local away: number? = nil
		if onlyUnseen then
			if focusing then
				return
			end
			shown, away = unseen(latest)
			if badgeSetter then
				badgeSetter(#shown)
			end
			if #shown == 0 then
				return
			end
		end
		if onlyUnseen and focusing then
			return
		end
		render(shown, if onlyUnseen then Strings.logTitle else Strings.logTitleAll, away)
		showPanel()
		if onlyUnseen then
			fetchLog(true) -- the while-away panel is on screen: now it counts as seen (retries like the first fetch)
		end
	end)
end

-- Bring one raid's row into view and make its Revenge button the thing the eye lands on.
local function highlightRow(raidId: string)
	local target: Frame? = nil
	for _, child in scroll:GetChildren() do
		if child:IsA("Frame") and child:GetAttribute("RaidId") == raidId then
			target = child
			break
		end
	end
	if not target then
		return
	end
	task.wait() -- let the list layout place the rows
	local rowTop = target.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y
	scroll.CanvasPosition = Vector2.new(0, math.max(rowTop - 4, 0))
	local stroke = target:FindFirstChildOfClass("UIStroke")
	local button = target:FindFirstChild("Revenge")
	if stroke then
		stroke.Color = C.gold
		stroke.Thickness = Theme.stroke.normal + 2
	end
	if Theme.reducedMotion() then
		return
	end
	if stroke then
		TweenService:Create(
			stroke,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
			{ Thickness = Theme.stroke.normal }
		):Play()
	end
	if button and button:IsA("GuiObject") then
		local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		scale.Parent = button
		TweenService
			:Create(
				scale,
				TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true),
				{ Scale = 1.08 }
			)
			:Play()
	end
end

-- The OpenRevenge push: show the full log with that raid in focus. Nothing is joined here; the
-- player taps Revenge. If the entry is missing the log still opens, plainly.
local function openForRaid(raidId: string)
	if type(raidId) ~= "string" or raidId == "" then
		return
	end
	focusing = true
	task.spawn(function()
		local fetched = fetchLog(true)
		if not fetched then
			return
		end
		latest = fetched
		renderFeed()
		if badgeSetter then
			badgeSetter(0)
		end
		render(latest, Strings.logTitleAll, nil)
		showPanel()
		highlightRow(raidId)
	end)
end

local function buildFeed(gui: ScreenGui)
	local box = Theme.panel(gui, "RaidFeed", UDim2.fromOffset(250, 38), UDim2.new(1, -16, 0, 16))
	box.AnchorPoint = Vector2.new(1, 0)
	box.Visible = false
	-- Top right, but under the onboarding hint (8 + up to 56 tall) when the card would reach into the
	-- hint's strip (narrow PC windows); the full-size PC layout keeps the corner.
	local function place()
		local band = HudLayout.topBand("desktop", gui.AbsoluteSize.X)
		local clash = gui.AbsoluteSize.X - 16 - 250 < band.right + 8
		box.Position = UDim2.new(1, -16, 0, if clash then 72 else 16)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
	local head = Theme.bodyText(box, Theme.type.caption, C.inkMute)
	head.Text = Theme.upper(Strings.logRecent)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.Size = UDim2.new(1, -24, 0, 18)
	head.Position = UDim2.fromOffset(12, 8)
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.Size = UDim2.new(1, -24, 1, -34)
	rows.Position = UDim2.fromOffset(12, 28)
	rows.Parent = box
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 2)
	list.Parent = rows
	local open = Instance.new("TextButton")
	open.Name = "Open"
	open.BackgroundTransparency = 1
	open.Text = ""
	open.Size = UDim2.fromScale(1, 1)
	open.Parent = box
	open.Activated:Connect(function()
		Audio.play("uiClick") -- raw tap overlay on the feed box, so it plays its own press sound
		openLog(false)
	end)
	feed, feedRows = box, rows
end

function RaidLogController.start()
	RaidApi.start()
	local gui = Ui.screenGui("RaidLog", 6, player:WaitForChild("PlayerGui"))

	-- A button in the left-edge menu stack on every input (MenuController owns the layout), so the
	-- Raid Log is never hidden behind a tip. A red badge counts raids on my den I have not seen.
	-- On PC the live feed box (top right) comes too.
	local menu = require(script.Parent:WaitForChild("MenuController")) :: any
	menuHost = menu
	local b = menu.stackButton("RaidLog", Strings.logButton)
	local _, setBadge = Theme.badge(b)
	badgeSetter = setBadge
	b.Activated:Connect(function()
		openLog(false)
	end)
	logButton = b
	if DESKTOP then
		-- L opens the log on PC (the key cap is on the stack button).
		game:GetService("ContextActionService"):BindAction("RaidNight_raidLog", function(_, state)
			if state == Enum.UserInputState.Begin and b.Visible then
				if panel.Visible then
					panel.Visible = false
				else
					openLog(false)
				end
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.L)
		buildFeed(gui)
		-- The feed card sits top right, where the Shop and Raid Portal panels reach: hide it under any panel.
		PadNav.onOpenChanged(function(anyOpen: boolean)
			if feed then
				feed.Visible = feedHasRows and not anyOpen
			end
		end)
	end

	local maxSize = if DESKTOP then Vector2.new(760, 600) else Vector2.new(620, 360)
	panel = LogKit.popup(gui, "LogPanel", C.raid, UDim2.fromScale(0.64, 0.86), maxSize, Strings.ribbonRaidLog)
	PadNav.register(panel, nil, true)
	ReportCard.build(gui)
	panel.Position = UDim2.fromScale(0.58, 0.5) -- keep the left stack and Glow counter clear
	PanelFit.bind(panel) -- and the touch jump button

	titleLabel = Theme.text(panel, Theme.type.title + 4, C.revenge)
	titleLabel.Size = UDim2.new(1, -80, 0, 34)
	titleLabel.Position = UDim2.fromOffset(16, 14)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left

	subLabel = Theme.bodyText(panel, Theme.type.label, C.inkDim)
	subLabel.Size = UDim2.new(1, -80, 0, 18)
	subLabel.Position = UDim2.fromOffset(16, 48)
	subLabel.TextXAlignment = Enum.TextXAlignment.Left

	local x = LogKit.closeX(panel)
	x.Activated:Connect(function()
		panel.Visible = false
	end)

	scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Entries"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.Size = UDim2.new(1, -24, 1, -140)
	scroll.Position = UDim2.fromOffset(12, 72)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = panel
	Ui.scrollCue(scroll, Theme.color.panel, nil)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, Theme.space.s2)
	layout.Parent = scroll

	local help = Theme.bodyText(panel, 14, C.inkDim)
	help.Name = "ReportReplayHelp"
	help.TextScaled = false
	help.TextSize = 14
	help.TextWrapped = true
	help.TextXAlignment = Enum.TextXAlignment.Left
	help.AnchorPoint = Vector2.new(0, 1)
	help.Position = UDim2.new(0, 16, 1, -Theme.space.s3)
	help.Size = UDim2.new(1, -180 - Theme.space.s3, 0, Theme.size.tapMin)
	help.Text = Strings.logHelp
	help.Visible = false
	helpLabel = help
	menu.onChanged(function(open: boolean)
		if open then
			ReportCard.close(false)
			panel.Visible = false -- one screen at a time
		end
	end)

	local den = LogKit.ghost(panel, "ToMyDen", Strings.toMyDen, UDim2.fromOffset(140, Theme.size.tapMin))
	den.AnchorPoint = Vector2.new(1, 1)
	den.Position = UDim2.new(1, -Theme.space.s3, 1, -Theme.space.s3)
	den.Activated:Connect(function()
		panel.Visible = false
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
			panel.Visible = false
		end
	end)

	RaidApi.revengeClosed:Connect(function(revengeRaidId: string, how: string)
		closedTokens[revengeRaidId] = how
		ReportCard.refresh()
		local closer = rowClosers[revengeRaidId]
		if closer then
			closer(how)
		end
	end)
	RaidApi.raidStarted:Connect(function()
		ReportCard.close(false)
		panel.Visible = false
		if logButton then
			logButton.Visible = false
		end
		if feed then
			feed.Visible = false
		end
	end)
	RaidApi.raidEnded:Connect(function()
		if logButton then
			logButton.Visible = true
		end
		renderFeed()
	end)

	-- A launch from a notification: the push may have landed before this screen existed.
	RaidApi.openRevenge:Connect(function(raidId: string)
		RaidApi.takeOpenRevenge()
		openForRaid(raidId)
	end)
	local queued = RaidApi.takeOpenRevenge()
	if queued then
		openForRaid(queued)
	end

	-- On login: open first if anything happened while away.
	openLog(true)
end

return RaidLogController
