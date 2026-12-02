--!strict
--[[
	Source guards for night events (F23): rules that hold in the text of server code, which Lune
	cannot run. The pure rules are in Events.spec.
]]
local expect = require("../lib/expect")
local source = require("../lib/source")

local SERVICE = "src/Server/Services/EventService.luau"

local tests = {}

local function code(path: string): string
	return source.codeOnly(source.read(path))
end

tests["EventService never writes the event fields or calls the pure writers (DataService only)"] = function()
	local text = code(SERVICE)
	for _, field in { "moonShards", "eventBuys", "eventShardsToday" } do
		expect.falsy(string.find(text, `{field}%s*=[^=]`), `EventService assigns {field}`)
		expect.falsy(string.find(text, `%.{field}%f[%W]`), `EventService touches profile.{field}`)
	end
	expect.falsy(string.find(text, "Events.buy(", 1, true), "Events.buy")
	expect.falsy(string.find(text, "Events.grantShards(", 1, true), "Events.grantShards")
	expect.truthy(string.find(text, "DataService.buyEventItem(", 1, true), "buys through DataService")
	expect.truthy(string.find(text, "DataService.grantEventShards(", 1, true), "grants through DataService")
end

tests["only DataService writes the event fields"] = function()
	local fs = require("@lune/fs")
	local here = debug.info(1, "s")
	local root = assert(string.match(here, "^(.*)[/\\]tests[/\\]specs[/\\][^/\\]+$"))
	local function walk(relative: string, out: { string })
		for _, entry in fs.readDir(`{root}/{relative}`) do
			local path = `{relative}/{entry}`
			if fs.isDir(`{root}/{path}`) then
				walk(path, out)
			elseif string.match(entry, "%.luau$") then
				table.insert(out, path)
			end
		end
	end
	local files: { string } = {}
	walk("src/Server", files)
	for _, path in files do
		if path ~= "src/Server/Services/DataService.luau" and not string.find(path, "/Packages/", 1, true) then
			local text = code(path)
			for _, field in { "moonShards", "eventBuys", "eventShardsToday" } do
				expect.falsy(string.find(text, `{field}%s*=[^=]`), `{path} assigns {field}`)
			end
		end
	end
end

tests["EventService never mentions Config.Flags (FlagService and StudioFlags own flags)"] = function()
	expect.falsy(string.find(code(SERVICE), "Config.Flags", 1, true))
	expect.truthy(string.find(code(SERVICE), "StudioFlags.eventsOn()", 1, true), "reads the flag through eventsOn")
end

tests["every GetAttribute sits inside a function that checks IsStudio()"] = function()
	for _, path in { SERVICE, "src/Server/StudioFlags.luau" } do
		local text = code(path)
		local from = 1
		local seen = 0
		while true do
			local at = string.find(text, "GetAttribute", from, true)
			if at == nil then
				break
			end
			seen += 1
			local before = string.sub(text, 1, at)
			local fnStart = 1
			for position in string.gmatch(before, "()\nlocal function") do
				fnStart = math.max(fnStart, position :: number)
			end
			for position in string.gmatch(before, "()\nfunction") do
				fnStart = math.max(fnStart, position :: number)
			end
			-- The guard must wrap the read: the text after the last IsStudio() in the function is
			-- `and <read>` or `then return` (of `if not ... IsStudio() then return`).
			local inFunction = string.sub(before, fnStart)
			local lastGuard = 0
			for position in string.gmatch(inFunction, "()IsStudio%(%)") do
				lastGuard = position :: number
			end
			expect.truthy(lastGuard > 0, `{path}: GetAttribute without IsStudio`)
			local tail = string.sub(inFunction, math.max(1, lastGuard - 20))
			expect.truthy(
				-- the early return is a top-level statement of the function (one tab), not inside a branch
				string.match(inFunction, "\n\tif not RunService:IsStudio%(%) then\n\t\treturn")
					-- or the read is chained after `RunService:IsStudio() and`
					or string.match(tail, "RunService:IsStudio%(%)%s+and%s"),
				`{path}: the IsStudio() check does not guard the read`
			)
			from = at + 1
		end
		expect.truthy(seen >= 1, `{path}: found an attribute read`)
	end
end

tests["EventService has no wisp or pickup remote, and Net names none"] = function()
	local text = code(SERVICE)
	for name in string.gmatch(text, 'Instance%.new%("(Remote%w+)"') do
		expect.falsy(name, "EventService creates a remote by a literal class")
	end
	for _, call in string.gmatch(text, 'remoteOf%("(%w+)", ([^)]+)%)') do
		expect.truthy(string.find(call, "Net.", 1, true), `remote {call} is named by Net`)
	end
	-- Remote names are the `Name = "Name",` lines of Net.Requests and Net.Pushes.
	local remotes = 0
	for name in string.gmatch(code("src/Shared/Net.luau"), '\n\t(%w+) = "%1",') do
		remotes += 1
		expect.falsy(string.find(string.lower(name), "wisp", 1, true), `remote {name} names a wisp`)
		expect.falsy(string.find(string.lower(name), "pickup", 1, true), `remote {name} names a pickup`)
	end
	expect.truthy(remotes > 20, "found the remote declarations")
end

tests["PurchaseService never mentions shards (they are earn-only)"] = function()
	local text = string.lower(code("src/Server/Services/PurchaseService.luau"))
	expect.falsy(string.find(text, "shard", 1, true))
	expect.falsy(string.find(text, "moon", 1, true))
end

tests["the escape hook sits inside the counted-once branch of RaidEvents.succeeded"] = function()
	local text = code("src/Server/Raid/RaidEvents.luau")
	local body = source.functionBody(text, "RaidEvents.succeeded")
	expect.truthy(body, "found RaidEvents.succeeded")
	local b = body :: string
	local gate = string.find(b, 'type(lifetime) ~= "number"', 1, true)
	local call = string.find(b, "onEscape", 1, true)
	local count = string.find(b, "countSuccessfulRaid", 1, true)
	expect.truthy(gate and call and count, "gate, call and count all present")
	expect.truthy((count :: number) < (gate :: number), "the count comes first")
	expect.truthy((gate :: number) < (call :: number), "onEscape is after the number gate (a counted raid only)")
	local _, calls = string.gsub(b, "events%.onEscape", "")
	expect.eq(calls, 2, "one type check and one call")
	expect.truthy(string.find(b, "pcall(events.onEscape", 1, true), "under pcall")
end

tests["both raid paths pass their revenge flag to RaidEvents.succeeded"] = function()
	local text = code("src/Server/Services/RaidService.luau")
	expect.truthy(string.find(text, "RaidEvents.succeeded(raiderUserId, raidId, isRevenge)", 1, true), "live")
	expect.truthy(
		string.find(text, "RaidEvents.succeeded(run.raiderUserId, run.raidId, run.isRevenge)", 1, true),
		"async"
	)
end

tests["a wisp pickup samples the player first and a failed check refuses it"] = function()
	local service = code("src/Server/Services/RaidService.luau")
	local body = source.functionBody(service, "RaidService.recentJump") or ""
	local sample = string.find(body, "sampleMove(player)", 1, true)
	local read = string.find(body, "MoveWatch.recentJump", 1, true)
	expect.truthy(sample and read and sample < read, "recentJump samples before it reads the watch")
	local text = code(SERVICE)
	expect.truthy(string.find(text, "pcall(RaidService.recentJump, player)", 1, true), "pickup calls it")
	expect.truthy(string.find(text, "if not ok or jumped then", 1, true), "a pcall failure is a refusal")
	expect.falsy(string.find(text, "if ok and jumped", 1, true), "no fail-open check")
end

tests["Lighting is snapshotted before it is applied and restored before the event is cleared"] = function()
	local text = code(SERVICE)
	local apply = source.functionBody(text, "applyLighting") or ""
	local snap = string.find(apply, "snapshot = snap", 1, true)
	local firstWrite = string.find(apply, "applyKeys(", 1, true)
	expect.truthy(snap and firstWrite and snap < firstWrite, "snapshot recorded before the first write")
	local _, assigns = string.gsub(apply, "snapshot = snap", "")
	expect.eq(assigns, 1, "assigned once, up front")
	local stop = string.match(text, "local function stopEvent%(%).-\nend\n") or ""
	local restore = string.find(stop, "pcall(restoreLighting)", 1, true)
	local clear = string.find(stop, "active = nil", 1, true)
	expect.truthy(restore and clear and restore < clear, "restore (under pcall) before active is cleared")
end

tests["a refused buy answers with the real balance and the item is looked up before the buy"] = function()
	local text = code(SERVICE)
	local body = string.match(text, "local function onBuy%(.-\nend\n") or ""
	local lookup = string.find(body, "item == nil", 1, true)
	local buy = string.find(body, "DataService.buyEventItem(", 1, true)
	expect.truthy(lookup and buy and lookup < buy, "unknown item refused before the buy")
	expect.falsy(string.find(body, 'refusal("UnknownItem", 0)', 1, true), "no zero balance in a refusal")
end

tests["EventService starts after PurchaseService in Main"] = function()
	local text = code("src/Server/Main.server.luau")
	local purchase = string.find(text, '"PurchaseService"', 1, true)
	local event = string.find(text, '"EventService"', 1, true)
	expect.truthy(purchase and event and event > purchase, "order")
end

return tests
