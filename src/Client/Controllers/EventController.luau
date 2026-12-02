--!strict
--[[
	EventController (owner: ui agent, F23): the night event (Haunted Moon) pill and panel.
	The pill sits on the Glow pill's row, right of the Settings gear, and shows only while the server
	says an event is active (GetEventState on join, EventChanged after). The panel (a MenuController
	screen, so it never stacks over another panel) shows the end time, the Moon Shard balance, the
	wisp odds, and the shop. Everything shown comes from the server's EventState (built from the same
	Config rows the rolls use); nothing is hard-coded here. The client sends only an item id to
	BuyEventItem and prints the server's answer. Event music (Config.Events row music.id, 0 = none)
	goes through Audio.setEventMusic, which obeys the music setting.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local CritterCatalog = require(Shared:WaitForChild("CritterCatalog")) :: any
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local Toast = require(Client:WaitForChild("Raid"):WaitForChild("Toast"))
local Strings = require(Client:WaitForChild("Hud"):WaitForChild("Strings"))
local HudMath = require(Client:WaitForChild("Hud"):WaitForChild("HudMath"))
local HudLayout = require(Client:WaitForChild("Hud"):WaitForChild("HudLayout"))
local EventMath = require(Client:WaitForChild("Hud"):WaitForChild("EventMath"))
local HatchBus = require(Client:WaitForChild("Hud"):WaitForChild("HatchBus"))
local Fx = require(Client:WaitForChild("Ui"):WaitForChild("Fx"))
local Audio = require(Client:WaitForChild("Sound"):WaitForChild("Audio"))
local Request = require(Client:WaitForChild("Request"))
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local MenuController = require(script.Parent:WaitForChild("MenuController")) :: any
local Theme = Ui.theme

local EventController = {}

local PANEL_ID = "Event"
local FETCH_WAITS = { 2, 4, 8, 16, 30 } -- GetEventState allows 5 per 10 s; this stays far inside it

local player = Players.LocalPlayer
local desktop = false

local state: EventMath.State? = nil
local gotPush = false
local dirty = true
local pill: TextButton
local pillName: TextLabel
local pillTime: TextLabel
local gui: ScreenGui
local content: Frame
local ribbonTitle: TextLabel? = nil
local timeLabel: TextLabel? = nil
local endsLabel: TextLabel? = nil
local scroll: ScrollingFrame
local pending: { [string]: boolean } = {}
local messages: { [string]: { text: string, bad: boolean } } = {}
local messageToken = 0
local startedFor: { [string]: boolean } = {} -- events whose start banner already showed this session
local capDay = -1 -- the UTC day the "that is all for today" toast last showed
local musicEvent: string? = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function inRaid(): boolean
	return player:GetAttribute("RaidHudActive") == true
end

local function isOpen(): boolean
	return MenuController.currentId() == PANEL_ID
end

-- Pill ------------------------------------------------------------------------------------------

local function layoutPill()
	local view = gui.AbsoluteSize
	if view.X <= 0 then
		return
	end
	local g = HudLayout.leftGroup(if desktop then "desktop" else "phone", view.X, view.Y, MenuController.STACK_COUNT)
	local r = HudLayout.eventPill(g, view.X)
	pill.Position = UDim2.fromOffset(r.x, r.y)
	pill.Size = UDim2.fromOffset(r.w, r.h)
end

-- The free-egg card (a new player's first screen) sits where the pill would: while it covers the
-- pill's rect, the pill waits.
local function coveredByCard(): boolean
	local egg = player.PlayerGui:FindFirstChild("FreeEgg", true) :: GuiObject?
	if not egg or not egg.Visible then
		return false
	end
	local p, s = pill.AbsolutePosition, pill.AbsoluteSize
	local ep, es = egg.AbsolutePosition, egg.AbsoluteSize
	return HudLayout.overlaps({ x = p.X, y = p.Y, w = s.X, h = s.Y }, { x = ep.X, y = ep.Y, w = es.X, h = es.Y })
end

local function updatePill()
	local live = EventMath.live(state, now())
	-- Hidden while any panel is open (the Egg odds panel and every menu screen), like the hint is.
	local show = live and not inRaid() and not coveredByCard() and not PadNav.anyOpen()
	if show and not pill.Visible then
		pill.Visible = true
		Fx.pop(pill)
	elseif not show then
		pill.Visible = false
	end
	if live and state then
		pillName.Text = state.name or Strings.eventTitleFallback
		local left = EventMath.countdown(state.endsAt, now())
		local goalId, have, need = EventMath.goal(state)
		local goalName = if goalId then Strings.eventItemNames[goalId] or EventMath.humanize(goalId) else nil
		-- The time left stays visible while the goal line shows: it takes the top line (the name is
		-- on the panel), so the pill keeps its two lines and its size.
		if goalName ~= nil and left ~= "" and left ~= "Ending" then
			pillName.Text = Strings.format(Strings.eventPillTime, { time = left })
		end
		pillTime.Text = if left == "Ending"
			then Strings.eventPillEnding
			elseif goalName ~= nil and have >= need then Strings.format(
				Strings.eventPillGoalDone,
				{ item = goalName }
			)
			elseif goalName ~= nil then Strings.format(Strings.eventPillGoal, {
				item = goalName,
				have = tostring(have),
				need = tostring(need),
			})
			else if left == "" then "" else Strings.format(Strings.eventPillTime, { time = left })
	end
end

-- Panel -----------------------------------------------------------------------------------------

local function label(parent: Instance, text: string, size: number, color: Color3, order: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Theme.body
	l.TextSize = size
	l.TextColor3 = color
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.TextWrapped = true
	l.RichText = true
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.Size = UDim2.fromScale(1, 0)
	l.LayoutOrder = order
	l.Text = text
	l.ZIndex = 10
	l.Parent = parent
	return l
end

local function head(parent: Instance, text: string, color: Color3, order: number): TextLabel
	local l = label(parent, text, Theme.type.label + 2, color, order)
	l.Font = Theme.display
	Theme.textStroke(l, 1.5)
	return l
end

local function newCard(order: number): Frame
	local c = Instance.new("Frame")
	c.Name = "Card"
	c.LayoutOrder = order
	c.Size = UDim2.new(1, -8, 0, 0)
	c.AutomaticSize = Enum.AutomaticSize.Y
	c.BackgroundColor3 = Theme.color.panelRaised
	c.BorderSizePixel = 0
	c.ZIndex = 9
	Theme.corner(c, Theme.radius.lg)
	Theme.outline(c, Theme.stroke.thin)
	Theme.padding(c, 10, 8)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = c
	c.Parent = content
	return c
end

local function percentList(rows: { { [string]: any } }): { string }
	local chances = {}
	for _, r in rows do
		table.insert(chances, r.chance)
	end
	return HudMath.percentLabels(chances)
end

-- "Common 60%   Uncommon 25% ..." with the tier names in their colours.
local function oddsLine(
	rows: { { [string]: any } },
	key: string,
	nameOf: (string) -> string,
	colorOf: (string) -> Color3?
): string
	local labels = percentList(rows)
	local parts = {}
	for i, r in rows do
		local name = nameOf(r[key])
		local color = colorOf(r[key])
		table.insert(
			parts,
			if color then `<font color="#{color:ToHex()}">{name}</font> {labels[i]}` else `{name} {labels[i]}`
		)
	end
	return table.concat(parts, "   ")
end

local function itemName(row: EventMath.Row): string
	local named = Strings.eventItemNames[row.id]
	if named then
		return named
	end
	local species = if row.speciesId then CritterCatalog.get(row.speciesId) else nil
	return if species then species.name else EventMath.humanize(row.id)
end

local function setMessage(id: string, text: string?, bad: boolean)
	messageToken += 1
	local mine = messageToken
	messages[id] = if text then { text = text, bad = bad } else nil
	dirty = true
	if isOpen() then
		EventController.refresh()
	end
	if text then
		task.delay(10, function()
			if mine == messageToken and messages[id] then
				messages[id] = nil
				dirty = true
				if isOpen() then
					EventController.refresh()
				end
			end
		end)
	end
end

local function buy(row: EventMath.Row)
	if pending[row.id] then
		return
	end
	pending[row.id] = true
	dirty = true
	EventController.refresh()
	-- Only the item id goes up. The server owns the price, the limit and the roll.
	Request.invoke(Net.Requests.BuyEventItem, function(ok, result)
		task.delay(0.4, function()
			pending[row.id] = nil
			dirty = true
			if isOpen() then
				EventController.refresh()
			end
		end)
		if not ok or type(result) ~= "table" then
			setMessage(row.id, Strings.eventErrOther, true)
			return
		end
		if result.ok == true then
			local critter = result.critter
			local species = if type(critter) == "table" then CritterCatalog.get(critter.speciesId) else nil
			if species then
				-- The popup also shows the odds of this look: from the shop row the server sent.
				local shown = table.clone(critter)
				local odds = row.mutationOdds
				if odds and type(critter.mutation) == "string" then
					local labels = percentList(odds)
					for i, o in odds do
						if o.mutation == critter.mutation then
							shown.lookChance = labels[i]
						end
					end
				end
				HatchBus.fire(shown)
				local look = if type(critter.mutation) == "string" and critter.mutation ~= "None"
					then Strings.eventMutNames[critter.mutation] or critter.mutation
					else nil
				setMessage(
					row.id,
					if look
						then Strings.format(Strings.eventGotLook, { look = look, name = species.name })
						else Strings.format(Strings.eventGot, { name = species.name }),
					false
				)
			else
				setMessage(row.id, Strings.format(Strings.eventGot, { name = itemName(row) }), false)
			end
			-- The server's own answer: the new balance and one more bought. The EventChanged push
			-- that follows replaces both.
			local s = state
			if s then
				if type(result.shards) == "number" and result.shards == result.shards and result.shards >= 0 then
					s.shards = math.floor(result.shards)
				end
				row.bought += 1
			end
		else
			setMessage(row.id, (Strings :: any)[EventMath.reasonKey(result.reason)], true)
		end
	end, row.id)
end

local function buildHeader(s: EventMath.State, order: number)
	local c = Instance.new("Frame")
	c.Name = "Header"
	c.LayoutOrder = order
	c.Size = UDim2.new(1, -8, 0, 84)
	c.BackgroundColor3 = Theme.color.panelRaised
	c.BorderSizePixel = 0
	c.ZIndex = 9
	Theme.corner(c, Theme.radius.lg)
	Theme.outline(c, Theme.stroke.thin)
	c.Parent = content

	local clock = Instance.new("Frame")
	clock.BackgroundTransparency = 1
	clock.Size = UDim2.fromOffset(26, 26)
	clock.Position = UDim2.fromOffset(10, 10)
	clock.ZIndex = 10
	clock.Parent = c
	Theme.icon("clock", clock, Theme.color.gold)

	timeLabel = Ui.label(c, Ui.DISPLAY, Theme.type.buttonText, Theme.color.gold)
	local t = timeLabel :: TextLabel
	t.Name = "Time"
	t.Size = UDim2.new(0.5, -46, 0, 30)
	t.Position = UDim2.fromOffset(40, 8)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 10
	endsLabel = Ui.label(c, Ui.BODY, Theme.type.caption, Theme.color.inkMute)
	local e = endsLabel :: TextLabel
	e.Name = "EndsAt"
	e.Size = UDim2.new(0.5, -14, 0, 38)
	e.Position = UDim2.fromOffset(12, 40)
	e.TextXAlignment = Enum.TextXAlignment.Left
	e.TextWrapped = true
	e.ZIndex = 10
	local when = ""
	if s.endsAt then
		local ok, text = pcall(function()
			return DateTime.fromUnixTimestamp(s.endsAt :: number):FormatLocalTime("ddd h:mm A", "en-us")
		end)
		if ok and type(text) == "string" then
			when = Strings.format(Strings.eventEndsAt, { when = text })
		end
	end
	e.Text = when

	local gem = Instance.new("Frame")
	gem.BackgroundTransparency = 1
	gem.Size = UDim2.fromOffset(26, 26)
	gem.Position = UDim2.new(0.5, 6, 0, 10)
	gem.ZIndex = 10
	gem.Parent = c
	Theme.icon("diamond", gem, Theme.color.shard)
	local count = Ui.label(c, Ui.DISPLAY, Theme.type.number, Theme.color.shard)
	count.Name = "Shards"
	count.Size = UDim2.new(0.5, -46, 0, 32)
	count.Position = UDim2.new(0.5, 38, 0, 7)
	count.TextXAlignment = Enum.TextXAlignment.Left
	count.Text = tostring(s.shards)
	count.ZIndex = 10
	local unit = Ui.label(c, Ui.BODY, Theme.type.caption, Theme.color.inkDim)
	unit.Size = UDim2.new(0.5, -14, 0, 18)
	unit.Position = UDim2.new(0.5, 8, 0, 40)
	unit.TextXAlignment = Enum.TextXAlignment.Left
	unit.Text = Strings.eventShardsUnit
	unit.ZIndex = 10
	local today = Ui.label(c, Ui.BODY, Theme.type.caption, Theme.color.inkMute)
	today.Size = UDim2.new(0.5, -14, 0, 18)
	today.Position = UDim2.new(0.5, 8, 0, 60)
	today.TextXAlignment = Enum.TextXAlignment.Left
	today.ZIndex = 10
	if s.shardsToday and s.dailyCap then
		today.Text =
			Strings.format(Strings.eventShardsToday, { n = tostring(s.shardsToday), cap = tostring(s.dailyCap) })
	elseif s.shardsToday then
		today.Text = Strings.format(Strings.eventShardsTodayNoCap, { n = tostring(s.shardsToday) })
	end
end

local function buildShopCard(row: EventMath.Row, s: EventMath.State, order: number)
	local c = newCard(order)
	c.Name = "Item_" .. row.id
	local title = Instance.new("Frame")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 28)
	title.LayoutOrder = 1
	title.ZIndex = 10
	title.Parent = c
	local name = Ui.label(title, Ui.DISPLAY, Theme.type.buttonText, Theme.color.ink)
	name.Size = UDim2.fromScale(0.6, 1)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = itemName(row)
	name.ZIndex = 10
	local price = Ui.label(title, Ui.DISPLAY, Theme.type.buttonText, Theme.color.shard)
	price.AnchorPoint = Vector2.new(1, 0)
	price.Position = UDim2.fromScale(1, 0)
	price.Size = UDim2.fromScale(0.4, 1)
	price.TextXAlignment = Enum.TextXAlignment.Right
	price.Text = Strings.format(Strings.eventPrice, { n = tostring(row.price) })
	price.ZIndex = 10

	local order2 = 4 -- the Buy button is order 2 and its message 3, so Buy shows without scrolling
	local species = if row.speciesId then CritterCatalog.get(row.speciesId) else nil
	if row.kind == "egg" then
		label(c, Strings.eventEggNote, Theme.type.caption, Theme.color.inkDim, order2)
		order2 += 1
		if row.tierOdds and #row.tierOdds > 0 then
			head(c, Strings.eventEggWhichHead, Theme.color.gold, order2)
			label(
				c,
				oddsLine(row.tierOdds, "tier", function(t)
					return t
				end, function(t)
					return Theme.color.tier[t]
				end),
				Theme.type.caption,
				Theme.color.ink,
				order2 + 1
			)
			label(c, Strings.oddsEqual, Theme.type.caption - 1, Theme.color.inkMute, order2 + 2)
			order2 += 3
		end
		if row.mutationOdds and #row.mutationOdds > 0 then
			head(c, Strings.eventEggLookHead, Theme.color.gold, order2)
			label(
				c,
				oddsLine(row.mutationOdds, "mutation", function(m)
					return Strings.eventMutNames[m] or m
				end, function(_)
					return nil
				end),
				Theme.type.caption,
				Theme.color.ink,
				order2 + 1
			)
			order2 += 2
		end
	elseif species then
		label(
			c,
			Strings.format(Strings.eventPrizeNote, {
				glow = HudMath.abbreviate(species.glowPerSecond),
			}),
			Theme.type.caption,
			Theme.color.inkDim,
			order2
		)
		order2 += 1
	end
	if row.limit then
		label(
			c,
			Strings.format(Strings.eventLimit, { n = tostring(row.limit) }),
			Theme.type.caption,
			Theme.color.gold,
			order2
		)
		order2 += 1
	end

	local view = EventMath.buyView(row, s.shards)
	local button = Ui.button(c, "Buy_" .. row.id, Strings.eventBuy, Theme.color.go, UDim2.new(1, 0, 0, 48))
	button.LayoutOrder = 2
	button.ZIndex = 10
	if pending[row.id] then
		Ui.setButton(button, Strings.eventBuying, Theme.color.go, false)
	elseif view.kind == "soldOut" then
		Ui.setButton(button, Strings.eventSoldOut, Theme.color.go, false)
	elseif view.kind == "need" then
		Ui.setButton(
			button,
			if view.need == 1
				then Strings.eventNeedMoreOne
				else Strings.format(Strings.eventNeedMore, { n = tostring(view.need) }),
			Theme.color.go,
			false
		)
	else
		Ui.setButton(button, Strings.eventBuy, Theme.color.go, true)
		button.Activated:Connect(function()
			buy(row)
		end)
	end
	local msg = messages[row.id]
	if msg then
		label(c, msg.text, Theme.type.body, if msg.bad then Theme.color.revenge else Theme.color.go, 3)
	end
end

local function buildWisps(s: EventMath.State, order: number)
	local odds = s.wispOdds
	local c = newCard(order)
	c.Name = "Wisps"
	head(c, Strings.eventWispHead, Theme.color.gold, 1)
	label(c, Strings.eventWispSub, Theme.type.caption, Theme.color.inkDim, 2)
	if not odds then
		return
	end
	local labels = percentList(odds :: any)
	local colors = { Theme.color.inkDim, Theme.color.glow, Theme.color.shard }
	local function row(o: number, a: string, b: string, cc: string, color: Color3, bold: boolean)
		local r = Instance.new("Frame")
		r.BackgroundTransparency = 1
		r.Size = UDim2.new(1, 0, 0, 24)
		r.LayoutOrder = o
		r.ZIndex = 10
		r.Parent = c
		for i, text in { a, b, cc } do
			local l = Ui.label(r, if bold then Ui.BODY else Ui.DISPLAY, Theme.type.body, color)
			l.Size = UDim2.fromScale(1 / 3, 1)
			l.Position = UDim2.fromScale((i - 1) / 3, 0)
			l.TextXAlignment = if i == 1
				then Enum.TextXAlignment.Left
				elseif i == 2 then Enum.TextXAlignment.Center
				else Enum.TextXAlignment.Right
			l.Text = text
			l.ZIndex = 10
		end
	end
	row(3, Strings.eventWispColKind, Strings.eventWispColShards, Strings.eventWispColChance, Theme.color.inkMute, true)
	for i, o in odds do
		row(
			3 + i,
			Strings.format(Strings.eventWispName, { kind = o.kind }),
			tostring(o.shards),
			labels[i],
			colors[math.min(i, #colors)],
			false
		)
	end
end

local function render()
	local s = state
	for _, child in content:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	timeLabel, endsLabel = nil, nil
	if ribbonTitle then
		ribbonTitle.Text = if s and s.active and s.name then s.name else Strings.eventTitleFallback
	end
	if not s or not s.active then
		local c = newCard(1)
		label(c, if s then Strings.eventNone else Strings.eventLoading, Theme.type.body, Theme.color.ink, 1)
		return
	end
	local keep = scroll.CanvasPosition
	buildHeader(s, 1)
	local howTo = label(content, Strings.eventHowTo, Theme.type.caption + 1, Theme.color.ink, 2)
	howTo.Name = "HowTo"
	howTo.Size = UDim2.new(1, -8, 0, 0)
	local order = 3
	head(content, Strings.eventShopHead, Theme.color.gold, order).Size = UDim2.new(1, -8, 0, 0)
	order += 1
	for _, row in s.shop or {} do
		buildShopCard(row, s, order)
		order += 1
	end
	buildWisps(s, order)
	local keepCard = newCard(order + 1)
	label(keepCard, Strings.eventKeep, Theme.type.caption, Theme.color.inkDim, 1)
	task.defer(function()
		scroll.CanvasPosition =
			Vector2.new(0, math.min(keep.Y, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y)))
	end)
end

function EventController.refresh()
	if dirty then
		dirty = false
		render()
	end
	local s = state
	if s and timeLabel then
		local left = EventMath.countdown(s.endsAt, now())
		timeLabel.Text = if left == "Ending" or left == ""
			then Strings.eventPillEnding
			else Strings.format(Strings.eventEndsIn, { time = left })
	end
end

-- State ------------------------------------------------------------------------------------------

local function eventRow(eventId: string?): any
	local list = if type(Config.Events) == "table" then Config.Events.list else nil
	if type(list) ~= "table" or eventId == nil then
		return nil
	end
	for _, row in list do
		if type(row) == "table" and row.id == eventId then
			return row
		end
	end
	return nil
end

-- Event music: from the event's Config row (id 0 = none). Restored when the event ends.
local function syncMusic()
	local want = if EventMath.live(state, now()) and state then state.eventId else nil
	if want == musicEvent then
		return
	end
	musicEvent = want
	local row = eventRow(want)
	local music = if row and type(row.music) == "table" then row.music else nil
	Audio.setEventMusic(if music then music.id else nil, if music then music.volume else nil)
end

local function apply(raw: any)
	local s = EventMath.sanitize(raw)
	if not s then
		return
	end
	local wasLive = EventMath.live(state, now())
	state = s
	dirty = true
	if s.active then
		if s.gained and s.gained > 0 or s.capped then
			local day = math.floor(now() / 86400)
			if s.capped and capDay ~= day then
				capDay = day
				Toast.show(
					if s.gained and s.gained > 0
						then Strings.format(Strings.eventCappedWith, { n = tostring(s.gained) })
						else Strings.eventCapped
				)
			elseif s.gained and s.gained > 0 then
				Toast.show(Strings.format(Strings.eventGained, { n = tostring(s.gained) }))
			end
		end
	elseif wasLive then
		pending, messages = {}, {}
	end
	syncMusic()
	updatePill()
	if s.active and EventMath.live(s, now()) and s.eventId and not startedFor[s.eventId] then
		startedFor[s.eventId] = true -- the one-time "it is here" banner, in words a child reads
		Toast.show(Strings.format(Strings.eventStart, { name = s.name or Strings.eventTitleFallback }), 6)
	end
	if not EventMath.live(s, now()) and isOpen() then
		MenuController.close() -- the event is over: the panel goes with it
	elseif isOpen() then
		EventController.refresh()
	end
end

local lastSync = -math.huge

-- Asks the server for the balance again (on open, and every 15 s while open), so the panel can never
-- stay stale if a push is missed. Rate-limited here (the remote allows 5 per 10 s).
function EventController.sync()
	if os.clock() - lastSync < 3 then
		return
	end
	lastSync = os.clock()
	Request.invoke(Net.Requests.GetEventState, function(ok, result)
		if ok and type(result) == "table" then
			apply(result)
		end
	end)
end

local function fetch()
	for attempt = 1, #FETCH_WAITS + 1 do
		if gotPush then
			return
		end
		local done = false
		local answered = false
		Request.invoke(Net.Requests.GetEventState, function(ok, result)
			done = true
			if ok and type(result) == "table" and not gotPush then
				answered = true
				apply(result)
			end
		end)
		while not done do
			task.wait(0.1)
		end
		if answered then
			return
		end
		local wait = FETCH_WAITS[attempt]
		if not wait then
			return
		end
		task.wait(wait)
	end
end

function EventController.start()
	desktop = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled()) == "desktop"
	gui = Ui.screenGui("Event", 1, player:WaitForChild("PlayerGui")) -- same layer as the HUD; the free-egg card (2) and menu panels (3) cover it

	pill = Theme.button(gui, "EventPill", "", Theme.color.lock, UDim2.fromOffset(150, 45))
	pill.Visible = false
	pillName = pill:FindFirstChild("Title") :: TextLabel
	pillName.Size = UDim2.new(1, -12, 0.5, -2)
	pillName.Position = UDim2.fromOffset(6, 3)
	pillTime = Theme.text(pill, Theme.type.caption, Theme.color.gold)
	pillTime.Name = "TimeLeft"
	pillTime.Size = UDim2.new(1, -12, 0.42, -2)
	pillTime.Position = UDim2.new(0, 6, 0.5, 0)
	pillTime.ZIndex = pillName.ZIndex
	if desktop then
		Theme.keyBadge(pill, HudLayout.KEYS.event)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutPill)
	layoutPill()
	PadNav.onOpenChanged(updatePill)
	pill.Activated:Connect(function()
		MenuController.toggle(PANEL_ID)
		EventController.sync()
	end)

	MenuController.register({
		id = PANEL_ID,
		label = Strings.eventMenuLabel,
		color = Theme.color.lock,
		title = Strings.eventTitleFallback,
		noButton = true,
		build = function(body)
			scroll = body
			local frame = body.Parent
			local ribbon = if frame then frame:FindFirstChild("Ribbon") else nil
			ribbonTitle = if ribbon then ribbon:FindFirstChild("Title") :: TextLabel? else nil
			content = Instance.new("Frame")
			content.Name = "Content"
			content.BackgroundTransparency = 1
			content.Size = UDim2.fromScale(1, 0)
			content.AutomaticSize = Enum.AutomaticSize.Y
			content.ZIndex = 9
			content.Parent = body
			local list = Instance.new("UIListLayout")
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 8)
			list.Parent = content
			return function()
				EventController.refresh()
			end
		end,
	})

	-- PC: M opens and closes the panel while an event runs (Pass: nothing else loses the key).
	if desktop then
		ContextActionService:BindAction("RaidNight_Event", function(_, inputState)
			if inputState == Enum.UserInputState.Begin and pill.Visible then
				MenuController.toggle(PANEL_ID)
				EventController.sync()
			end
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode[HudLayout.KEYS.event :: string])
	end

	-- A raid starting closes the panel and hides the pill (the raid screens own the view).
	player:GetAttributeChangedSignal("RaidHudActive"):Connect(function()
		if inRaid() and isOpen() then
			MenuController.close()
		end
		updatePill()
	end)

	-- One tick a second: the countdowns, and the pill going away after the end if no push came.
	task.spawn(function()
		while true do
			task.wait(1)
			if state and state.active then
				updatePill()
				if not EventMath.live(state, now()) then
					syncMusic()
					if isOpen() then
						MenuController.close()
					end
				elseif isOpen() then
					EventController.refresh()
					if os.clock() - lastSync >= 15 then
						EventController.sync()
					end
				end
			end
		end
	end)

	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild("Remotes")
		local push = remotes:WaitForChild(Net.Pushes.EventChanged, 30)
		if push and push:IsA("RemoteEvent") then
			push.OnClientEvent:Connect(function(raw: any)
				gotPush = true
				apply(raw)
			end)
		end
		fetch()
	end)
end

return EventController
