--!strict
--[[
	NotificationService (owner: notifications agent)

	Experience notifications through the public Open Cloud user-notification API, plus the
	opt-in timing. All WHEN/WHAT rules are pure and tested in Shared/NotificationRules.luau; this
	file is the Roblox glue. Everything is behind the live `notifications` flag (default off).

	Platform limits: opted-in users 13+ only (the platform rejects anyone else, we log and move
	on); one notification per user per day per experience; opt-in prompt once per 30 days.

	Secret (name only; the value lives in Studio Secrets, never in code):
	  NotificationsApiKey        Open Cloud key with the user-notification write scope
	Message ids of the Creator Dashboard strings go in MESSAGE_IDS below (see the PR description).

	Server API (called by other services; none of these may throw):
	  onLoss(event)                       a defender lost something in a raid (see LossReport).
	                                      raiderName is the Roblox DisplayName/username, never
	                                      player-typed text.
	                                      Call after the escrow debit has committed. It can run on
	                                      either server: the raider's, or the defender's (message
	                                      path), so two servers may report the same loss. Deduped
	                                      by raidId in the NotificationState_v1 record, so a loss
	                                      is handled once. Works for online and offline defenders.
	  onStorageSample(userId, stored, capacity)
	                                      owner of storage numbers calls this (login, collect,
	                                      periodic); sends the combined Glow-loss notification.
	  onSuccessfulRaid(player, successfulRaids)
	                                      raider just finished a successful raid; successfulRaids
	                                      is their lifetime count including this one.
	  launchRaidId(player) -> string?     raidId carried by the join's launch data, if any
	                                      (Player:GetJoinData().LaunchData). Untrusted: the revenge
	                                      screen must still verify the revenge token for it.

	Opt-in prompt: ExperienceNotificationService:PromptOptIn is client-only. The server decides
	when (state + rules) and pushes Net.Pushes.PromptNotificationOptIn (no payload) to that player;
	one prompt may be pending per player. The client checks CanPromptOptInAsync, prompts, then
	sends Net.Requests.ReportOptInResult ({ shown, accepted }). The server accepts it only while a
	prompt is pending (cleared on use or leave), validates the types
	(Rules.cleanOptInReport) and rate-limits it (Net.Limits.ReportOptInResult). promptedAt (the
	30-day clock) is saved only when shown = true. optin_prompted is tracked at the push,
	optin_result when the client reports shown = true.

	Persistence: its own DataStore ("NotificationState_v1", one small record per user, written
	with UpdateAsync) so it works for offline defenders without touching another player's
	profile. If data adds profile fields instead, swap `Store` (get/update) and nothing else.

	Analytics: every event goes through `track` below, which forwards to
	AnalyticsService.trackNotification (notification_sent incl. result Throttled or Capped (our own daily cap),
	notification_join, optin_prompted, optin_result).
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net")) :: any
local RateLimit = require(Shared:WaitForChild("RateLimit")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local Rules = require(Shared:WaitForChild("NotificationRules")) :: any
local Matchmaking = require(Shared:WaitForChild("Matchmaking")) :: any
local AnalyticsService = require(script.Parent:WaitForChild("AnalyticsService")) :: any
local DataService = require(script.Parent:WaitForChild("DataService")) :: any
local FlagService = require(script.Parent:WaitForChild("FlagService")) :: any

local SECRET_API_KEY = "NotificationsApiKey"
-- Message ids are not secret (they only name a dashboard string). Kian pastes them here after
-- creating the strings; an empty id means "not created yet" and that category never sends.
local MESSAGE_IDS: { [string]: string } = {
	revenge = "",
	storage = "",
}
local ENDPOINT = "https://apis.roblox.com/cloud/v2/users/%d/notifications"

export type LossReport = {
	defenderUserId: number,
	raiderUserId: number, -- analytics only: logged on when the defender is not in this server
	raidId: string,
	raiderName: string,
	-- "Critter" when a critter was taken (critterName set), "Glow" when only Glow was taken.
	kind: "Critter" | "Glow",
	critterName: string?, -- display name from the catalog, never a player-typed string
}

local NotificationService = {}

local realStore: DataStore? = nil
local cache: { [number]: Rules.State } = {}
local queued: { [number]: { () -> () } } = {} -- per-user work queue; present while that user is being handled
local promptEvent: RemoteEvent? = nil
local openRevengeEvent: RemoteEvent? = nil
local pendingPrompt: { [number]: boolean } = {} -- pushed, not yet answered
local reportLimits: { [number]: any } = {} -- RateLimit state per user

-- Studio-only overrides, set by the NotificationTestHook and nowhere else (see the end of this
-- file). While `flag` is true the service runs on memory only and never calls HTTP: a send is
-- recorded in `wouldSend` instead. Config is frozen and never changed.
local studio = {
	flag = nil :: boolean?, -- notifications flag override
	wouldSend = {} :: { [number]: { any } }, -- userId -> recorded sends
	trace = {} :: { [number]: { string } }, -- userId -> what each loss / raid / launch decided
	claim = {} :: { [number]: { [string]: any } }, -- userId -> today's claim (day, raid, critter)
	optIn = {} :: { [number]: { [string]: any } }, -- userId -> pushes, last shown / accepted
	openRevenge = {} :: { [number]: { string } }, -- userId -> raidIds pushed via OpenRevenge
}
local STUDIO_LOG_MAX = 20

local function enabled(): boolean
	-- The Studio hook may turn sends on, but StudioFlagOff_notifications still wins.
	if FlagService.studioForcedOff("notifications") then
		return false
	end
	if studio.flag ~= nil then
		return studio.flag
	end
	return FlagService.get("notifications")
end

-- The DataStore, or nil while the hook's override is on (memory only, so a playtest never writes
-- a real record).
local function activeStore(): DataStore?
	if studio.flag == true then
		return nil
	end
	return realStore
end

-- Playtest readouts (Studio only, in memory, bounded). Never read by any rule.
local function note(userId: number, text: string)
	if not RunService:IsStudio() then
		return
	end
	local list = studio.trace[userId]
	if not list then
		list = {}
		studio.trace[userId] = list
	end
	table.insert(list, text)
	if #list > STUDIO_LOG_MAX then
		table.remove(list, 1)
	end
end

-- Single analytics call point: forwards to AnalyticsService, which maps and validates the fields.
-- Events: notification_sent, notification_join, optin_prompted, optin_result. Never throws.
local function track(event: string, fields: { [string]: any })
	local ok, err = pcall(AnalyticsService.trackNotification, event, fields)
	if not ok then
		warn(`[Notifications] analytics {event} errored: {err}`)
	end
end

-- nil = the stored state could not be read: callers fail closed (no send).
local function loadState(userId: number, store: DataStore?): Rules.State?
	local cached = cache[userId]
	if cached then
		return cached
	end
	local state: Rules.State = {}
	if store then
		local ok, value = pcall(function()
			return (store :: DataStore):GetAsync(tostring(userId))
		end)
		if ok and type(value) == "table" then
			state = {
				lastSentDay = if type(value.lastSentDay) == "number" then value.lastSentDay else nil,
				glowLossPending = value.glowLossPending == true,
				promptedAt = if type(value.promptedAt) == "number" then value.promptedAt else nil,
				seenRaids = if type(value.seenRaids) == "table" then value.seenRaids else nil,
			}
		elseif not ok then
			warn(`[Notifications] state read failed for {userId}; skipping`)
			return nil
		end
	end
	cache[userId] = state
	return state
end

-- Claims today's send slot in the store before the POST so two servers cannot both send.
-- The transform re-reads the stored record (never the local cache) and aborts if today is taken.
-- Returns true plus the previous lastSentDay (for release), or false when not claimed.
local function claimDay(userId: number, store: DataStore?, now: number): (boolean, number?)
	local today = Rules.dayOf(now)
	if not store then
		local cached = cache[userId] or {}
		if cached.lastSentDay == today then
			return false, nil
		end
		local previous = cached.lastSentDay
		cached.lastSentDay = today
		cache[userId] = cached
		return true, previous
	end
	local previous: number? = nil
	local ok, result = pcall(function()
		return (store :: DataStore):UpdateAsync(tostring(userId), function(old)
			local record: { [string]: any } = if type(old) == "table" then old else {}
			if record.lastSentDay == today then
				return nil -- abort: already claimed today
			end
			previous = if type(record.lastSentDay) == "number" then record.lastSentDay else nil
			return {
				lastSentDay = today,
				glowLossPending = record.glowLossPending == true,
				promptedAt = if type(record.promptedAt) == "number" then record.promptedAt else nil,
				seenRaids = record.seenRaids,
			}
		end)
	end)
	if not ok then
		warn(`[Notifications] claim failed for {userId}; skipping`)
		return false, nil
	end
	-- UpdateAsync returns nil when the transform aborted.
	return result ~= nil, previous
end

-- Marks a raidId handled in the stored record (inside UpdateAsync, so two servers cannot both
-- pass). Returns true when this call is the first to see it; false for a duplicate or when the
-- store could not be reached (fail closed: no send).
local function claimRaid(userId: number, store: DataStore?, raidId: string): boolean
	if not store then
		local cached = cache[userId] or {}
		local list, isNew = Rules.noteRaid(cached.seenRaids, raidId)
		cached.seenRaids = list
		cache[userId] = cached
		return isNew
	end
	local ok, result = pcall(function()
		return (store :: DataStore):UpdateAsync(tostring(userId), function(old)
			local record: { [string]: any } = if type(old) == "table" then old else {}
			local list, isNew = Rules.noteRaid(record.seenRaids, raidId)
			if not isNew then
				return nil -- abort: another server already handled this raid
			end
			record.seenRaids = list
			return record
		end)
	end)
	if not ok then
		warn(`[Notifications] raid dedupe failed for {userId}; skipping`)
		return false
	end
	if result ~= nil and type(result.seenRaids) == "table" then
		local cached = cache[userId]
		if cached then
			cached.seenRaids = result.seenRaids
		end
	end
	return result ~= nil
end

-- Gives the slot back after a failed POST (best effort; only if it is still our claim).
local function releaseDay(userId: number, store: DataStore?, now: number, previous: number?)
	local today = Rules.dayOf(now)
	local cached = cache[userId]
	if cached and cached.lastSentDay == today then
		cached.lastSentDay = previous
	end
	if not store then
		return
	end
	pcall(function()
		(store :: DataStore):UpdateAsync(tostring(userId), function(old)
			if type(old) ~= "table" or old.lastSentDay ~= today then
				return nil
			end
			old.lastSentDay = previous
			return old
		end)
	end)
end

local function saveState(userId: number, store: DataStore?, state: Rules.State)
	cache[userId] = state
	if not store then
		return
	end
	local ok = pcall(function()
		(store :: DataStore):UpdateAsync(tostring(userId), function(old)
			-- Merge into the stored record; never lower lastSentDay (another server may have
			-- claimed a later day).
			local record: { [string]: any } = if type(old) == "table" then old else {}
			local storedDay = if type(record.lastSentDay) == "number" then record.lastSentDay else nil
			local day = state.lastSentDay
			if storedDay ~= nil and (day == nil or storedDay > day) then
				day = storedDay
			end
			record.lastSentDay = day
			record.glowLossPending = state.glowLossPending
			if state.promptedAt ~= nil then
				record.promptedAt = state.promptedAt
			end
			return record
		end)
	end)
	if not ok then
		warn(`[Notifications] state write failed for {userId}`)
	end
end

-- One POST. Returns true only when the platform accepted it. Throttled (429), not-opted-in,
-- under-13 and every other failure are normal: log and return false, never retry.
local function postNotification(
	userId: number,
	category: string,
	parameters: { [string]: string },
	launchData: string?,
	recordOnly: boolean -- the hook's mode when the event entered; a later flag change cannot make it real
): (boolean, boolean?) -- sent, and true when the outcome is unknown (the request errored: do not free the slot)
	if (recordOnly or studio.flag == true) and RunService:IsStudio() then
		-- The hook's override: record what would have gone out; no key, no message id, no HTTP.
		local list = studio.wouldSend[userId]
		if not list then
			list = {}
			studio.wouldSend[userId] = list
		end
		table.insert(list, {
			at = os.time(),
			category = category,
			template = category,
			raider = parameters.raider,
			critter = parameters.critter,
			launchData = launchData,
		})
		if #list > STUDIO_LOG_MAX then
			table.remove(list, 1)
		end
		return true
	end
	local messageId = MESSAGE_IDS[category]
	if messageId == nil or messageId == "" then
		warn(`[Notifications] no message id for {category}; not sending`)
		return false
	end
	local okKey, apiKey = pcall(HttpService.GetSecret, HttpService, SECRET_API_KEY)
	if not okKey then
		warn("[Notifications] API key secret missing; not sending")
		return false
	end

	local apiParameters = {}
	for key, value in parameters do
		apiParameters[key] = { stringValue = value }
	end
	local payload: { [string]: any } = {
		messageId = messageId,
		type = "MOVE_TO_EXPERIENCE",
		parameters = apiParameters,
		analyticsData = { category = category },
	}
	if launchData then
		payload.joinExperience = { launchData = launchData }
	end
	local body = {
		source = { universe = `universes/{game.GameId}` },
		payload = payload,
	}

	local ok, response = pcall(function()
		return HttpService:RequestAsync({
			Url = string.format(ENDPOINT, userId),
			Method = "POST",
			Headers = {
				["Content-Type"] = "application/json",
				["x-api-key"] = apiKey,
			},
			Body = HttpService:JSONEncode(body),
		})
	end)
	if not ok then
		warn(`[Notifications] request failed for {category}`)
		return false, true -- the platform may have accepted it (a timeout): keep the day claimed (review 13 nit 7)
	end
	if response.Success then
		return true
	end
	if response.StatusCode == 429 then
		warn(`[Notifications] throttled ({category}); not retrying`)
	else
		warn(`[Notifications] not sent ({category}) status {response.StatusCode}`)
	end
	return false
end

local MAX_QUEUED = 20

-- One handler at a time per user; overlapping events wait their turn (a Glow-only loss being
-- stored must not make a critter loss, a prompt or a saved prompt time vanish).
local function withLock(userId: number, fn: () -> ())
	local queue = queued[userId]
	if queue then
		if #queue < MAX_QUEUED then
			table.insert(queue, fn)
		else
			warn(`[Notifications] queue full for {userId}; dropped one event`)
		end
		return
	end
	queue = { fn }
	queued[userId] = queue
	while #queue > 0 do
		local ok, err = pcall(table.remove(queue, 1) :: () -> ())
		if not ok then
			warn(`[Notifications] error: {err}`)
		end
	end
	queued[userId] = nil
	if realStore ~= nil and studio.flag ~= true and not Players:GetPlayerByUserId(userId) then
		cache[userId] = nil -- offline defenders are not kept in memory (with no store the cache IS the state)
	end
end

-- notification_sent for a loss. Roblox analytics need a Player in this server, and the defender is
-- usually offline (this runs on the raider's server), so then it is logged on the raider.
local function trackLoss(report: LossReport, fields: { [string]: any })
	local onDefender = Players:GetPlayerByUserId(report.defenderUserId) ~= nil
	fields.category = "revenge"
	fields.userId = if onDefender then report.defenderUserId else report.raiderUserId
	fields.attributedTo = if onDefender then "Defender" else "Raider"
	track("notification_sent", fields)
end

function NotificationService.onLoss(report: LossReport)
	if not enabled() then
		return
	end
	local recordOnly = studio.flag == true
	local store = activeStore() -- review 13 nit A: the store too is fixed when the event enters
	task.spawn(withLock, report.defenderUserId, function()
		local userId = report.defenderUserId
		local now = os.time()
		local state = loadState(userId, store)
		if not state then
			return
		end
		if not claimRaid(userId, store, report.raidId) then
			note(userId, `loss {report.raidId}: duplicate or store unreachable`)
			return -- duplicate report (both servers saved Debited) or store unreachable
		end
		local event: Rules.LossEvent = {
			kind = report.kind,
			raidId = report.raidId,
			raiderName = report.raiderName,
			critterName = report.critterName,
		}
		local decision = Rules.decideLoss(state, event, now, Config.Notifications.sendOnFirstCritterLost)
		note(userId, `loss {report.raidId} {report.kind}: {decision.action} {decision.reason}`)
		if decision.action == "Hold" then
			saveState(userId, store, Rules.afterGlowLoss(state))
			return
		elseif decision.action ~= "Send" then
			if decision.action == "Skip" and decision.reason == "DailyCapSpent" then
				trackLoss(report, { result = "Capped" })
			end
			return
		end

		local claimed, previous = claimDay(userId, store, now)
		if not claimed then
			note(userId, `loss {report.raidId}: day already claimed (Throttled)`)
			trackLoss(report, { result = "Throttled" })
			return
		end
		if RunService:IsStudio() then
			studio.claim[userId] = {
				day = Rules.dayOf(now),
				raidId = report.raidId,
				critter = report.critterName,
				raider = report.raiderName,
			}
		end
		local sent, unknown = postNotification(userId, "revenge", {
			raider = Rules.cleanParam(report.raiderName) :: string,
			critter = Rules.cleanParam(report.critterName) :: string,
		}, Rules.launchData(report.raidId), recordOnly)
		if not sent then
			note(userId, `loss {report.raidId}: send failed, slot {if unknown then "kept" else "given back"}`)
			studio.claim[userId] = nil
			if not unknown then
				releaseDay(userId, store, now, previous)
			end
		else
			cache[userId] = Rules.afterSend(state, "revenge", true, now)
			trackLoss(report, { result = "Sent" })
		end
	end)
end

function NotificationService.onStorageSample(userId: number, stored: number, capacity: number)
	if not enabled() then
		return
	end
	local recordOnly = studio.flag == true
	local store = activeStore() -- review 13 nit A: the store too is fixed when the event enters
	task.spawn(withLock, userId, function()
		local now = os.time()
		local state = loadState(userId, store)
		if not state then
			return
		end
		local decision =
			Rules.decideStorage(state, stored, capacity, Config.Notifications.storageNearlyFullShare, now, true)
		if decision.action ~= "Send" then
			return
		end
		local claimed, previous = claimDay(userId, store, now)
		if not claimed then
			track("notification_sent", { userId = userId, category = "storage", result = "Throttled" })
			return
		end
		local sent, unknown = postNotification(userId, "storage", {}, nil, recordOnly)
		if not sent then
			if not unknown then
				releaseDay(userId, store, now, previous)
			end
		else
			saveState(userId, store, Rules.afterSend(state, "storage", true, now))
			track("notification_sent", { userId = userId, category = "storage" })
		end
	end)
end

function NotificationService.onSuccessfulRaid(player: Player, successfulRaids: number)
	if not enabled() then
		return
	end
	local store = activeStore()
	task.spawn(withLock, player.UserId, function()
		local now = os.time()
		local state = loadState(player.UserId, store)
		if not state then
			return
		end
		if not Rules.shouldPromptOptIn(state, successfulRaids, now, true) then
			note(player.UserId, `raid count {successfulRaids}: no opt-in prompt`)
			return
		end
		local event = promptEvent
		if not event or pendingPrompt[player.UserId] then
			return
		end
		pendingPrompt[player.UserId] = true
		local ok, err = pcall(function()
			event:FireClient(player)
		end)
		if not ok then
			pendingPrompt[player.UserId] = nil
			warn(`[Notifications] opt-in push failed: {err}`)
			return
		end
		note(player.UserId, `raid count {successfulRaids}: opt-in prompt pushed`)
		if RunService:IsStudio() then
			local row = studio.optIn[player.UserId] or { pushes = 0 }
			row.pushes += 1
			studio.optIn[player.UserId] = row
		end
		track("optin_prompted", { userId = player.UserId })
	end)
end

-- The client's answer to a push. Not saved unless the prompt was actually shown.
local function onReportOptInResult(player: Player, payload: any)
	local userId = player.UserId
	if not enabled() then
		return
	end
	local state = reportLimits[userId]
	if not state then
		state = {}
		reportLimits[userId] = state
	end
	if not RateLimit.take(state, "ReportOptInResult", Net.Limits.ReportOptInResult, os.clock()) then
		return
	end
	if not pendingPrompt[userId] then
		return -- nothing was pushed to this player
	end
	local report = Rules.cleanOptInReport(payload)
	if not report then
		return -- malformed: the prompt stays pending
	end
	pendingPrompt[userId] = nil
	if RunService:IsStudio() then
		local row = studio.optIn[userId] or { pushes = 0 }
		row.shown = report.shown
		row.accepted = report.accepted
		studio.optIn[userId] = row
	end
	if not report.shown then
		return -- never reached the player (can't prompt, dismissed early): no clock, no event
	end
	NotificationService.recordOptInResult(player, report.accepted)
	local store = activeStore()
	task.spawn(withLock, userId, function()
		local current = loadState(userId, store)
		if current then
			saveState(userId, store, Rules.afterPrompt(current, os.time()))
		end
	end)
end

function NotificationService.recordOptInResult(player: Player, accepted: boolean)
	track("optin_result", { userId = player.UserId, accepted = accepted })
end

-- The raidId a join's data carries (a pure read: no analytics) (`joinData` is what Player:GetJoinData() returned), or nil.
local function raidIdFromJoinData(joinData: any): string?
	if type(joinData) ~= "table" then
		return nil
	end
	return Rules.parseLaunchData((joinData :: any).LaunchData)
end

function NotificationService.launchRaidId(player: Player): string?
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not ok then
		return nil
	end
	return raidIdFromJoinData(joinData)
end

--[[
	The server's verdict on a join's launch data: (raidId, "Valid") only when the data is a
	well-formed revenge launch AND this player's own profile still holds that revenge token
	(Matchmaking.liveRevengeToken: not spent, not expired, a real target, pair limit). Otherwise
	(nil, reason): "NotRevengeLaunch" or Matchmaking's reason (Invalid, NoToken, Expired, PairLimit),
	"Busy" while the profile is not loaded. Reads only. The launch data is never trusted.
]]
function NotificationService.checkLaunch(player: Player, joinData: any): (string?, string)
	local raidId = raidIdFromJoinData(joinData)
	if raidId == nil then
		return nil, "NotRevengeLaunch"
	end
	local profile = DataService.getProfile(player.UserId)
	if profile == nil then
		return nil, "Busy"
	end
	local token, why = Matchmaking.liveRevengeToken(profile, raidId, {}, os.time())
	if token == nil then
		return nil, why or "NoToken"
	end
	return raidId, "Valid"
end

--[[
	The join path: the server's verdict on `joinData`, and on a pass the OpenRevenge push to that
	player. Refused data is dropped without telling the client; revenge-shaped data that fails the
	re-check leaves a warn. Returns (pushed, reason). Called once per join (profile loaded) and by
	the Studio hook. Never throws.
]]
function NotificationService.deliverLaunch(player: Player, joinData: any): (boolean, string)
	if not enabled() then
		return false, "Off"
	end
	local ok, raidId, reason = pcall(NotificationService.checkLaunch, player, joinData)
	if not ok then
		warn(`[Notifications] launch check failed for {player.UserId}: {raidId}`)
		return false, "Error"
	end
	if raidId == nil then
		if reason ~= "NotRevengeLaunch" then
			warn(`[Notifications] launch data refused for {player.UserId}: {reason}`)
		end
		return false, reason
	end
	-- Counted only for a verified launch (forged data is no notification join), once per join.
	track("notification_join", { userId = player.UserId, raidId = raidId })
	local event = openRevengeEvent
	if not event or player.Parent ~= Players then
		return false, "NoRemote"
	end
	local fired = pcall(function()
		event:FireClient(player, raidId)
	end)
	if not fired then
		return false, "Error"
	end
	if RunService:IsStudio() then
		local list = studio.openRevenge[player.UserId] or {}
		table.insert(list, raidId)
		studio.openRevenge[player.UserId] = list
	end
	return true, "Valid"
end

local function onJoinLoaded(player: Player)
	local ok, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if ok then
		NotificationService.deliverLaunch(player, joinData)
	end
end

local function installRemotes()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local push = Instance.new("RemoteEvent")
	push.Name = Net.Pushes.PromptNotificationOptIn
	push.Parent = remotes
	promptEvent = push
	local open = Instance.new("RemoteEvent")
	open.Name = Net.Pushes.OpenRevenge
	open.Parent = remotes
	openRevengeEvent = open
	local report = Instance.new("RemoteEvent")
	report.Name = Net.Requests.ReportOptInResult
	report.OnServerEvent:Connect(function(player: Player, payload: any)
		local ok, err = pcall(onReportOptInResult, player, payload)
		if not ok then
			warn(`[Notifications] ReportOptInResult failed: {err}`)
		end
	end)
	report.Parent = remotes
end

-- Studio test hook ---------------------------------------------------------------------------------
--[[
	Studio only: ServerStorage.NotificationTestHook, a BindableFunction made by installTestHook when
	RunService:IsStudio() (never in a live server). From a Studio server context (execute_luau):
	  local H = game:GetService("ServerStorage").NotificationTestHook
	  H:Invoke("flag", "on" | "off" | "reset")   in-memory override of Flags.notifications (Config is
	                          never changed). While it is "on" the service uses memory only (no
	                          DataStore) and a send is RECORDED ("would send"), never posted: no HTTP,
	                          no key, no message id. "off" is the kill switch; "reset" is the Config value.
	  H:Invoke("optInResult", userId, accepted, shown?)   what the client's prompt returned (shown
	                          defaults true). Goes through the real ReportOptInResult handler, so it only
	                          counts while a prompt is pending. Needs flag on.
	  H:Invoke("launchData", userId, data)   the join path (deliverLaunch) on join data: a table like
	                          { LaunchData = "revenge:<raidId>" } (a bare string is wrapped). Pushes
	                          Net.Pushes.OpenRevenge only when well-formed AND the player's profile still
	                          holds that revenge token; `state` lists what was pushed. Needs flag on.
	  H:Invoke("successfulRaid", userId, count)   what RaidEvents does after a real escape: the opt-in
	                          rule for lifetime raid count `count` (1 = the first). Needs flag on.
	  H:Invoke("loss", userId, "Critter" | "Glow", raidId, raiderName, critterName?, raiderUserId?)   a loss on this
	                          defender through the real onLoss (dedupe, daily claim, would-send). The
	                          real path skips test dens (their ids are not accounts). Needs flag on.
	                          userId may be ANY id, including one that is not in this server (an
	                          offline defender; memory only, nothing is sent). raiderUserId (default:
	                          the first player here) is who analytics logs on when the defender is
	                          not in the server. resetDay and reset also accept an absent id.
	  H:Invoke("state", userId)              opt-in, daily claim, would-send log, decision trace
	  H:Invoke("resetDay", userId)           frees today's slot and clears the claim and would-send log
	  H:Invoke("reset", userId)              forgets all of this player's notification state
]]

local function playerOf(userId: any): Player?
	return if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
end

local function setFlag(value: any): string
	if not RunService:IsStudio() then
		return "error: Studio only"
	elseif value == "on" then
		studio.flag = true
	elseif value == "off" then
		studio.flag = false
	elseif value == "reset" then
		studio.flag = nil
	else
		return 'error: flag expects "on", "off" or "reset"'
	end
	return `notifications override {tostring(studio.flag)} (live {tostring(FlagService.get("notifications"))}); effective {tostring(
		enabled()
	)}`
end

-- Waits for the spawned handler of this user to finish (bounded).
local function settle(userId: number)
	task.wait(0.1)
	local deadline = os.clock() + 3
	while queued[userId] ~= nil and os.clock() < deadline do
		task.wait(0.1)
	end
end

local function stateText(userId: number): string
	local now = os.time()
	local today = Rules.dayOf(now)
	local saved = cache[userId]
	local lastSent = if saved then saved.lastSentDay else nil
	local optIn = studio.optIn[userId]
	local claim = studio.claim[userId]
	local parts = {
		`override {tostring(studio.flag)} effective {tostring(enabled())}`,
		`optIn pending {tostring(pendingPrompt[userId] == true)} pushes {if optIn then optIn.pushes else 0}`
			.. ` shown {tostring(if optIn then optIn.shown else nil)} accepted {tostring(
				if optIn then optIn.accepted else nil
			)}`
			.. ` promptedAt {tostring(if saved then saved.promptedAt else nil)}`,
		`day {today} lastSentDay {tostring(lastSent)} claimed {tostring(lastSent == today)}`
			.. (if claim then ` by raid {claim.raidId} critter {claim.critter} raider {claim.raider}` else ""),
		`glowLossPending {tostring(saved ~= nil and saved.glowLossPending == true)}`
			.. ` seenRaids {if saved and saved.seenRaids then #saved.seenRaids else 0}`,
	}
	local sends = studio.wouldSend[userId] or {}
	local lines = {}
	for _, entry in sends do
		table.insert(
			lines,
			`{entry.category}(raider {entry.raider}, critter {entry.critter}, launch {entry.launchData}, at {entry.at})`
		)
	end
	table.insert(parts, `openRevenge pushed [{table.concat(studio.openRevenge[userId] or {}, ",")}]`)
	table.insert(parts, `wouldSend {#sends}: [{table.concat(lines, "; ")}]`)
	table.insert(parts, `trace [{table.concat(studio.trace[userId] or {}, "; ")}]`)
	return table.concat(parts, " | ")
end

local function needOverride(): string?
	if studio.flag ~= true then
		return 'error: run ("flag", "on") first (the hook never sends or writes while the real flag decides)'
	end
	return nil
end

local function testHook(command: any, a: any, b: any, c: any, d: any, e: any, f: any): string
	if command == "flag" then
		return setFlag(a)
	elseif command == "state" then
		return if type(a) == "number" then stateText(a) else "error: state expects (userId)"
	elseif command == "launchData" then
		local player = playerOf(a)
		if not player then
			return "error: launchData expects (userId of a player here, data)"
		end
		local joinData = if type(b) == "string" then { LaunchData = b } else b
		local pushed, reason = NotificationService.deliverLaunch(player, joinData)
		note(player.UserId, `launchData: {reason}`)
		return if pushed
			then `accepted: OpenRevenge pushed ({reason}) | pushes {table.concat(studio.openRevenge[a] or {}, ",")}`
			else `refused ({reason}): nothing pushed`
	end
	local refusal = needOverride()
	if refusal then
		return refusal
	end
	-- loss, resetDay and reset also take a userId that is NOT in this server (an offline defender).
	local offlineOk = command == "loss" or command == "resetDay" or command == "reset"
	local player = playerOf(a)
	if not player and not (offlineOk and type(a) == "number" and a == a) then
		return if offlineOk
			then `error: {tostring(command)} expects (userId, ...)`
			else `error: {tostring(command)} expects (userId of a player here, ...)`
	end
	local userId = if player then player.UserId else a :: number
	if command == "optInResult" then
		if not player then
			return "error: optInResult expects (userId of a player here, ...)"
		end
		if type(b) ~= "boolean" or (c ~= nil and type(c) ~= "boolean") then
			return "error: optInResult expects (userId, accepted: boolean, shown?: boolean)"
		end
		local before = pendingPrompt[userId] == true
		onReportOptInResult(player, { shown = if c == nil then true else c, accepted = b })
		settle(userId)
		return `prompt was pending {tostring(before)}, now {tostring(pendingPrompt[userId] == true)} | {stateText(
			userId
		)}`
	elseif command == "successfulRaid" then
		if not player then
			return "error: successfulRaid expects (userId of a player here, count)"
		end
		if type(b) ~= "number" then
			return "error: successfulRaid expects (userId, count)"
		end
		NotificationService.onSuccessfulRaid(player, b)
		settle(userId)
		return stateText(userId)
	elseif command == "loss" then
		if (b ~= "Critter" and b ~= "Glow") or type(c) ~= "string" or type(d) ~= "string" then
			return 'error: loss expects (userId, "Critter"|"Glow", raidId, raiderName, critterName?)'
		end
		local firstPlayer = Players:GetPlayers()[1]
		NotificationService.onLoss({
			defenderUserId = userId,
			raiderUserId = if type(f) == "number" then f elseif firstPlayer then firstPlayer.UserId else 0,
			raidId = c,
			raiderName = d,
			kind = b,
			critterName = if type(e) == "string" then e else nil,
		})
		settle(userId)
		return stateText(userId)
	elseif command == "resetDay" then
		local saved = cache[userId]
		if saved then
			saved.lastSentDay = nil
		end
		studio.claim[userId] = nil
		studio.wouldSend[userId] = nil
		return stateText(userId)
	elseif command == "reset" then
		cache[userId] = nil
		pendingPrompt[userId] = nil
		reportLimits[userId] = nil
		studio.claim[userId] = nil
		studio.wouldSend[userId] = nil
		studio.trace[userId] = nil
		studio.optIn[userId] = nil
		studio.openRevenge[userId] = nil
		return stateText(userId)
	end
	return "error: unknown command"
end

local function installTestHook()
	if not RunService:IsStudio() then
		return
	end
	local bindable = Instance.new("BindableFunction")
	bindable.Name = "NotificationTestHook"
	bindable.OnInvoke = function(command: any, a: any, b: any, c: any, d: any, e: any, f: any): string
		local ok, result = pcall(testHook, command, a, b, c, d, e, f)
		return if ok then result else `error: {result}`
	end
	bindable.Parent = ServerStorage
end

function NotificationService.start()
	installRemotes() -- created even when the flag is off, so clients can WaitForChild safely
	Players.PlayerRemoving:Connect(function(player)
		cache[player.UserId] = nil
		pendingPrompt[player.UserId] = nil
		reportLimits[player.UserId] = nil
		studio.wouldSend[player.UserId] = nil
		studio.trace[player.UserId] = nil
		studio.claim[player.UserId] = nil
		studio.optIn[player.UserId] = nil
		studio.openRevenge[player.UserId] = nil
	end)
	DataService.onProfileLoaded(function(player: Player)
		if enabled() then
			onJoinLoaded(player)
		end
	end)
	if enabled() then
		local ok, ds = pcall(function()
			return DataStoreService:GetDataStore("NotificationState_v1")
		end)
		if ok then
			realStore = ds
		else
			warn("[Notifications] no DataStore; daily cap is per server only")
		end
	end
	installTestHook()
end

return NotificationService
