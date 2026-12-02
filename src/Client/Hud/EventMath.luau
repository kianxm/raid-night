--!strict
--[[
	EventMath (owner: ui agent, F23): pure display helpers for the night event pill and panel. No Roblox
	APIs, so Lune tests it. The server decides every price, odds table, limit and refusal; these only
	clean up and format what Net.EventState says. Nothing here is ever sent back to the server.
]]

local EventMath = {}

-- A pill left on screen after the event's end time (no EventChanged push arrived) hides after this long.
EventMath.GRACE_SECONDS = 5

local function num(v: any): number?
	if type(v) == "number" and v == v and v > -math.huge and v < math.huge then
		return v
	end
	return nil
end

local function whole(v: any, fallback: number): number
	local n = num(v)
	if n == nil or n < 0 then
		return fallback
	end
	return math.floor(n)
end

local function cleanChances(list: any, key: string): { { [string]: any } }?
	if type(list) ~= "table" then
		return nil
	end
	local out = {}
	for _, row in list do
		local chance = if type(row) == "table" then num(row.chance) else nil
		if type(row) ~= "table" or type(row[key]) ~= "string" or chance == nil or chance < 0 then
			return nil -- a malformed table is dropped whole, never shown half-right
		end
		local copy = table.clone(row)
		copy.chance = chance
		table.insert(out, copy)
	end
	return out
end

export type Row = {
	id: string,
	kind: string,
	price: number,
	speciesId: string?,
	limit: number?,
	bought: number,
	tierOdds: { { [string]: any } }?,
	mutationOdds: { { [string]: any } }?,
}

export type State = {
	active: boolean,
	shards: number,
	eventId: string?,
	name: string?,
	endsAt: number?,
	shardsToday: number?,
	dailyCap: number?,
	wispOdds: { { kind: string, chance: number, shards: number } }?,
	shop: { Row }?,
	gained: number?,
	capped: boolean?,
}

-- Turns the server's table into a safe copy, or nil when it is not an event state at all. An active
-- state needs a name; wrong-typed optional parts are dropped.
function EventMath.sanitize(raw: any): State?
	if type(raw) ~= "table" or type(raw.active) ~= "boolean" then
		return nil
	end
	local out: State = { active = raw.active, shards = whole(raw.shards, 0) }
	if not raw.active then
		return out
	end
	if type(raw.name) ~= "string" or raw.name == "" then
		return nil
	end
	out.name = raw.name
	out.eventId = if type(raw.eventId) == "string" then raw.eventId else nil
	out.endsAt = num(raw.endsAt)
	out.shardsToday = if num(raw.shardsToday) then whole(raw.shardsToday, 0) else nil
	out.dailyCap = if num(raw.dailyCap) then whole(raw.dailyCap, 0) else nil
	out.gained = if num(raw.gained) then whole(raw.gained, 0) else nil
	out.capped = if raw.capped == true then true else nil
	local wisps = cleanChances(raw.wispOdds, "kind")
	if wisps then
		local good = {}
		for _, w in wisps do
			table.insert(good, { kind = w.kind :: string, chance = w.chance :: number, shards = whole(w.shards, 0) })
		end
		out.wispOdds = good
	end
	if type(raw.shop) == "table" then
		local rows: { Row } = {}
		for _, r in raw.shop do
			if type(r) == "table" and type(r.id) == "string" and num(r.price) and type(r.kind) == "string" then
				table.insert(rows, {
					id = r.id,
					kind = r.kind,
					price = whole(r.price, 0),
					speciesId = if type(r.speciesId) == "string" then r.speciesId else nil,
					limit = if num(r.limit) then whole(r.limit, 0) else nil,
					bought = whole(r.bought, 0),
					tierOdds = cleanChances(r.tierOdds, "tier"),
					mutationOdds = cleanChances(r.mutationOdds, "mutation"),
				})
			end
		end
		out.shop = rows
	end
	return out
end

-- The pill shows only for an active event that has not run past its end by more than the grace.
function EventMath.live(state: State?, now: number): boolean
	if not state or not state.active then
		return false
	end
	local endsAt = state.endsAt
	return endsAt == nil or now < endsAt + EventMath.GRACE_SECONDS
end

-- Time left as two units at most: "2d 4h", "3h 20m", "12m 05s", "45s". "Ending" at zero.
function EventMath.countdown(endsAt: number?, now: number): string
	if endsAt == nil then
		return ""
	end
	local left = math.max(0, math.floor(endsAt - now))
	if left <= 0 then
		return "Ending"
	end
	local d, h, m, s = left // 86400, (left % 86400) // 3600, (left % 3600) // 60, left % 60
	if d > 0 then
		return string.format("%dd %dh", d, h)
	elseif h > 0 then
		return string.format("%dh %dm", h, m)
	elseif m > 0 then
		return string.format("%dm %02ds", m, s)
	end
	return string.format("%ds", s)
end

export type BuyView = { kind: "buy" | "need" | "soldOut", enabled: boolean, need: number }

-- What a shop row's button shows. The server still checks everything on the tap.
function EventMath.buyView(row: Row, shards: number): BuyView
	local limit = row.limit
	if limit ~= nil and row.bought >= limit then
		return { kind = "soldOut", enabled = false, need = 0 }
	end
	if shards < row.price then
		return { kind = "need", enabled = false, need = row.price - shards }
	end
	return { kind = "buy", enabled = true, need = 0 }
end

-- The pill's goal line: the first shop egg the player can still buy, as (id, have, need). `have` is
-- capped at `need`. nil when there is no such row. Display only (the server owns every price).
function EventMath.goal(s: State?): (string?, number, number)
	if s == nil or not s.active or s.shop == nil then
		return nil, 0, 0
	end
	for _, row in s.shop do
		if row.kind == "egg" and (row.limit == nil or row.bought < row.limit) then
			return row.id, math.min(s.shards, row.price), row.price
		end
	end
	return nil, 0, 0
end

-- Server refusal reason -> the Strings key that says it in plain words.
local REASON_KEYS: { [string]: string } = {
	SwitchedOff = "eventErrOff",
	NoEvent = "eventErrNone",
	UnknownItem = "eventErrItem",
	NotEnoughShards = "eventErrShards",
	Limit = "eventErrLimit",
	NotLoaded = "eventErrLoading",
}

function EventMath.reasonKey(reason: any): string
	return REASON_KEYS[if type(reason) == "string" then reason else ""] or "eventErrOther"
end

-- "moon_egg" -> "Moon Egg": the name shown when no display name is known for an item id.
function EventMath.humanize(id: string): string
	local words = {}
	for word in string.gmatch(id, "[^_]+") do
		table.insert(words, string.upper(string.sub(word, 1, 1)) .. string.sub(word, 2))
	end
	return table.concat(words, " ")
end

-- "1 shard" / "3 shards".
function EventMath.shardCount(n: number, one: string, many: string): string
	return string.format("%d %s", n, if n == 1 then one else many)
end

return EventMath
