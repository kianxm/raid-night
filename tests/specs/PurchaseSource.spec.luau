--!strict
--[[
	Source guards for P2.8 (Lune cannot run server code):
	  - The Glow-factor helper (D-030, D-032): Economy's accrue and collect functions appear in
	    src/Server only between IncomeService's BEGIN/END GLOW FACTOR HELPER markers, so every
	    server accrue of an online player pays that player's factor. Call sites still waiting for
	    their owner's handoff are listed in PENDING, exactly, and Config.Flags.purchases must stay
	    off while any remain (the C4 gate).
	  - ProcessReceipt answers PurchaseGranted in one place, only for Economy.processReceipt's
	    "PurchaseGranted", and PurchaseService never touches Glow balances.
]]

local fs = require("@lune/fs")

local expect = require("../lib/expect")
local source = require("../lib/source")
local Config = require("../../src/Shared/Config")
local Analytics = require("../../src/Shared/Analytics")

local INCOME = "src/Server/Services/IncomeService.luau"
local PURCHASE = "src/Server/Services/PurchaseService.luau"
local SNAPSHOT = "src/Server/Services/SnapshotService.luau"

-- Economy functions that accrue (or collect, which accrues): only the helper may call them.
local GUARDED = { "Economy%.accrue", "Economy%.collect", "Economy%.changeGlowInputs" }

-- Factor-1 accrues of an online player outside the helper, waiting for their owner (handoffs in
-- the P2.8 PR). When one lands, remove it here; the guard fails until you do. Landed: data's
-- EscrowService loadProfile and DataService seedTestSession (P2.8b, IncomeService.accrue).
-- Snapshots (matchmaking) are tracked separately in pendingNow.
local PENDING: { [string]: number } = {}

local function count(text: string, pattern: string): number
	return select(2, string.gsub(text, pattern, ""))
end

local function serverFiles(): { string }
	local here = debug.info(1, "s")
	local root = string.match(here, "^(.*)[/\\]tests[/\\]specs[/\\][^/\\]+$")
	assert(root, `cannot find the repo root from "{here}"`)
	local found: { string } = {}
	local function walk(relative: string)
		for _, name in fs.readDir(`{root}/{relative}`) do
			local path = `{relative}/{name}`
			if fs.isDir(`{root}/{path}`) then
				walk(path)
			elseif string.match(name, "%.luau?$") then
				table.insert(found, path)
			end
		end
	end
	walk("src/Server")
	table.sort(found)
	return found
end

-- IncomeService's code with the helper cut out, and the helper itself.
local function splitHelper(): (string, string)
	local raw = source.read(INCOME)
	local b1, b2 = string.find(raw, "%-%- BEGIN GLOW FACTOR HELPER[^\n]*\n")
	local e1, e2 = string.find(raw, "%-%- END GLOW FACTOR HELPER[^\n]*\n")
	expect.truthy(b1 and e1, "IncomeService has the helper markers")
	expect.eq(count(raw, "BEGIN GLOW FACTOR HELPER"), 1, "one BEGIN marker")
	expect.eq(count(raw, "END GLOW FACTOR HELPER"), 1, "one END marker")
	expect.truthy((b2 :: number) < (e1 :: number), "BEGIN before END")
	local helper = string.sub(raw, b2 :: number, (e1 :: number) - 1)
	local rest = string.sub(raw, 1, (b1 :: number) - 1) .. string.sub(raw, (e2 :: number) + 1)
	return source.codeOnly(rest), source.codeOnly(helper)
end

-- Pending sites outside IncomeService, as they stand.
local function pendingNow(): { [string]: number }
	local sites: { [string]: number } = {}
	for _, path in serverFiles() do
		if path ~= INCOME then
			local code = source.codeOnly(source.read(path))
			local n = 0
			for _, pattern in GUARDED do
				n += count(code, pattern)
			end
			if n > 0 then
				sites[path] = n
			end
		end
	end
	-- Regression guard (landed in P2.8m): snapshots of online players must accrue through the
	-- helper before Matchmaking.buildSnapshot's factor-1 accrue.
	local snapshot = source.codeOnly(source.read(SNAPSHOT))
	if
		string.find(snapshot, "Matchmaking%.buildSnapshot%(") and not string.find(snapshot, "IncomeService%.accrue%(")
	then
		sites[SNAPSHOT] = 1
	end
	return sites
end

local tests = {}

tests["Economy's accrue and collect are called in IncomeService only inside the helper"] = function()
	local rest, helper = splitHelper()
	for _, pattern in GUARDED do
		expect.eq(count(rest, pattern), 0, `no {pattern} outside the helper in IncomeService`)
	end
	expect.truthy(count(helper, "Economy%.accrueBoosted%(") >= 1, "the helper accrues at the factor")
	expect.eq(count(helper, "Economy%.changeGlowInputs%("), 1, "one place changes the factor")
	expect.truthy(string.find(rest, "DataService%.onProfileReleasing%(releaseGlow%)"), "final accrue on leave")
end

tests["outside IncomeService, only the listed handoffs still accrue (and only that often)"] = function()
	local now = pendingNow()
	local expected = table.clone(PENDING)
	for path, n in now do
		expect.eq(expected[path], n, `{path}: unexpected accrue/collect outside the helper`)
	end
	for path, n in expected do
		expect.eq(now[path], n, `{path}: the handoff landed? remove it from PENDING`)
	end
end

tests["purchases stay off while any online accrue skips the helper (C4 gate)"] = function()
	local any = next(pendingNow()) ~= nil
	if any then
		expect.eq(Config.Flags.purchases, false, "Config.Flags.purchases with pending factor-1 accrues")
	end
end

tests["every IncomeService request accrues through the helper before its handler"] = function()
	local rest = splitHelper()
	local guarded = source.functionBody(rest, "guarded") or ""
	local accrueAt = string.find(guarded, "IncomeService%.accrue%(profile, now%)")
	local handlerAt = string.find(guarded, "handler%(player, profile, now")
	expect.truthy(accrueAt and handlerAt and accrueAt < handlerAt, "accrue, then the handler with the same now")
	local push = source.functionBody(rest, "push") or ""
	expect.truthy(string.find(push, "IncomeService%.accrue%(profile, now%)"), "push accrues through the helper")
end

tests["ProcessReceipt grants in one place, only on processReceipt's PurchaseGranted"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	expect.eq(count(code, "Enum%.ProductPurchaseDecision%.PurchaseGranted"), 1, "one PurchaseGranted")
	expect.eq(count(code, "%.ProcessReceipt%s*="), 1, "one ProcessReceipt assignment")
	expect.eq(count(code, "Economy%.processReceipt%("), 1, "one processReceipt call")
	local wrapper = source.functionBody(code, "processReceipt") or ""
	expect.truthy(string.find(wrapper, "pcall%(decide, info%)"), "errors are NotProcessedYet")
	expect.truthy(
		string.find(
			wrapper,
			'if decision == "PurchaseGranted" then\n%s*return Enum%.ProductPurchaseDecision%.PurchaseGranted'
		),
		"PurchaseGranted only for processReceipt's answer"
	)
	local decide = source.functionBody(code, "decide") or ""
	-- B1 (#127): wait for the load (and the policy) before deciding, then fetch both again.
	local waitAt = string.find(decide, "profileOf%(userId%) ~= nil")
	local refetchAt = string.find(decide, "local profile = profileOf%(userId%)")
	local stepsAt = string.find(decide, "Economy%.processReceipt%(")
	expect.truthy(
		waitAt and refetchAt and stepsAt and waitAt < refetchAt and refetchAt < stepsAt,
		"wait, re-fetch, decide"
	)
	expect.truthy(string.find(decide, "state%.policyDone"), "a Robux-linked first grant waits for the policy")
	expect.eq(count(decide, "IncomeService%.refresh%("), 0, "refresh runs on its own thread (refreshLater)")
	expect.truthy(string.find(decide, "Profile%.recordReceipt%("), "receipts through C6's helper")
	expect.truthy(string.find(decide, "DataService%.saveNow%("), "a confirmed save")
	expect.truthy(string.find(decide, "data%.receipts%[purchaseId%]"), "the save must hold the receipt")
end

tests["PurchaseService never touches Glow balances or sells randomness"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	for _, pattern in { "%.glow%s*[%+%-]?=", "%.stored%s*[%+%-]?=", "buyEgg", "rollTier", "EggOdds" } do
		expect.eq(count(code, pattern), 0, `no {pattern} in PurchaseService`)
	end
	for _, pattern in GUARDED do
		expect.eq(count(code, pattern), 0, `no {pattern} in PurchaseService`)
	end
	expect.truthy(string.find(code, "IncomeService%.setGlowInputs%("), "factor inputs go through the helper")
end

-- P2.8c ------------------------------------------------------------------------------------------

tests["UpgradeGear is served by IncomeService: guarded, Glow only, through Economy.buyGear"] = function()
	local rest = splitHelper()
	expect.truthy(
		string.find(rest, "UpgradeGear = guarded%(Net%.Requests%.UpgradeGear, false, upgradeGear%)"),
		"rate-limited and accrued by guarded, refusals are false"
	)
	local upgrade = source.functionBody(rest, "upgradeGear") or ""
	expect.truthy(string.find(upgrade, 'type%(gearId%) ~= "string"'), "the client's id is type-checked")
	expect.eq(count(upgrade, "Economy%.buyGear%("), 1, "one buyGear call")
	expect.truthy(string.find(rest, "GearRules%.switchedOn%(gear, gearId%)"), "the gear kill switches")
	expect.truthy(string.find(rest, "upgradeCost = GearRules%.upgradeCost"), "GearRules' price")
	expect.truthy(string.find(rest, "setLevel = Profile%.setGearLevel"), "C6's level writer")
	local income = source.codeOnly(source.read(INCOME))
	for _, pattern in { "MarketplaceService", "ProcessReceipt", "Robux" } do
		expect.eq(count(income, pattern), 0, `no Robux in IncomeService ({pattern})`)
	end
	expect.eq(count(source.codeOnly(source.read(PURCHASE)), "buyGear"), 0, "PurchaseService never sells gear")
end

tests["DenState carries vaultSlots with the pass's slot, in the push and GetDenState"] = function()
	local rest = splitHelper()
	expect.eq(count(rest, "Economy%.denState%(profile, perks%.extraVaultSlots%("), 2, "push and GetDenState")
	expect.eq(count(rest, "Economy%.denState%(profile%)"), 0, "no DenState without the pass's slot")
end

tests["GetShopOffers is rate-limited, waits for the policy and uses Economy.shopOffers"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local get = source.functionBody(code, "getShopOffers") or ""
	expect.truthy(
		string.find(get, "RateLimit%.take%(state%.limits, Net%.Requests%.GetShopOffers, Net%.Limits%.GetShopOffers"),
		"rate-limited by its own limit"
	)
	expect.truthy(string.find(get, "state%.policyDone"), "waits for loadPolicy")
	expect.truthy(string.find(get, "policyKnown = state%.restricted ~= nil"), "reports an unknown policy")
	local offers = source.functionBody(code, "PurchaseService.offers") or ""
	expect.truthy(
		string.find(offers, "Economy%.shopOffers%(catalog%(%), PurchaseService%.policyOf%(userId%)"),
		"pure rules"
	)
	expect.truthy(string.find(code, "pcall%(getShopOffers, player%)"), "errors never reach the client")
end

-- F12 review 12: the Studio hook cannot reach a live server.
tests["the test hook is installed only in Studio, and studio overrides are written only by the hook"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local install = source.functionBody(code, "installTestHook") or ""
	expect.truthy(
		string.find(install, "^function installTestHook%(%)%s*if not RunService:IsStudio%(%) then%s*return%s*end"),
		"early return first"
	)
	local bindableAt = string.find(install, "Instance%.new", 1)
	local guardAt = string.find(install, "RunService:IsStudio%(%)")
	expect.truthy(guardAt and bindableAt and guardAt < bindableAt, "the guard comes before the hook is built")
	expect.eq(count(code, "installTestHook%(%)"), 2, "defined once, called once")
	-- studio.* assignments: only inside the hook's functions and the PlayerRemoving clears.
	local allowed = {}
	for _, name in { "setFlag", "setPolicy", "testHook" } do
		table.insert(allowed, source.functionBody(code, name) or "")
	end
	local remaining = code
	for _, body in allowed do
		expect.truthy(#body > 0, "hook function found")
		local from, to = string.find(remaining, body, 1, true)
		expect.truthy(from, "hook body located")
		remaining = string.sub(remaining, 1, (from :: number) - 1) .. string.sub(remaining, (to :: number) + 1)
	end
	local clears = 0
	for line in string.gmatch(remaining, "[^\n]+") do
		if string.find(line, "studio%.[%w_]+[%[%]%w_%.]*%s*=[^=]") and not string.find(line, "^%s*local ") then
			if string.find(line, "^%s*studio%.%w+%[player%.UserId%] = nil$") then
				clears += 1
			else
				expect.truthy(false, `studio override written outside the hook: {line}`)
			end
		end
	end
	expect.eq(clears, 3, "the three PlayerRemoving clears")
end

tests["Config.Flags.purchases is false, unconditionally"] = function()
	expect.eq(Config.Flags.purchases, false, "Config.Flags.purchases")
end

tests["a refused receipt is logged and sent to analytics; the offer list uses the profile"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local decide = source.functionBody(code, "decide") or ""
	expect.truthy(string.find(decide, 'track%(player, "purchase_refused"'), "refusal analytics")
	expect.truthy(string.find(decide, "refused receipt"), "refusal warn")
	expect.truthy(string.find(decide, "info%.CurrencySpent"), "logs what was spent")
	expect.truthy(string.find(decide, "undo = function"), "a failed grant takes the receipt back")
	local offers = source.functionBody(code, "PurchaseService.offers") or ""
	expect.truthy(string.find(offers, "os%.time%(%)"), "offers pass the clock")
end

tests["purchase analytics: only a first grant or a confirmed pass, never a redelivery"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local decide = source.functionBody(code, "decide") or ""
	expect.truthy(string.find(decide, "granted = ok"), "grant marks the first grant")
	local trackAt = string.find(decide, 'AnalyticsService%.track%(player, "purchase"')
	local guardAt = string.find(decide, "if granted and key and item then")
	expect.truthy(trackAt and guardAt and guardAt < trackAt, "logged only when this call granted")
	expect.eq(count(code, 'AnalyticsService%.track%(player, "purchase"'), 2, "products and passes")
end

tests["Lantern Night: every player hears the buyer, late joiners too, with whether it boosts them"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local one = source.functionBody(code, "announceLanternNight") or ""
	expect.truthy(string.find(one, 'announce:FireClient%(player, "LanternNight"'), "per player")
	expect.truthy(
		string.find(one, "boosted = policy%.purchasesEnabled == true and policy%.paidRandomRestricted == false"),
		"boosted fails closed"
	)
	expect.eq(count(code, "FireAllClients"), 0, "no shared payload: boosted differs per player")
	local added = source.functionBody(code, "onPlayerAdded") or ""
	local policyAt = string.find(added, "loadPolicy%(player%)")
	local announceAt = string.find(added, "announceLanternNight%(player%)")
	expect.truthy(policyAt and announceAt and policyAt < announceAt, "late joiners hear it after their policy")
end

-- Every analytics call in the economy services names a real event and economy flow.
tests["economy analytics call points use the P2.9 schema's events and flows"] = function()
	local wanted = {
		events = { "egg_bought", "critter_placed", "glow_collected", "purchase" },
		flows = { "Egg", "DenUpgrade", "GearUpgrade", "Collect", "DenCollect", "DenIncome", "DenOfflineIncome" },
	}
	local seenEvents, seenFlows = {}, {}
	for _, path in { INCOME, PURCHASE } do
		local code = source.codeOnly(source.read(path))
		for event in string.gmatch(code, 'AnalyticsService%.track%([^,]+, "([%w_]+)"') do
			expect.truthy(Analytics.EVENTS[event], `{path}: unknown event {event}`)
			seenEvents[event] = true
		end
		for flowId in string.gmatch(code, 'AnalyticsService%.economy%([^,]+, "(%w+)"') do
			expect.truthy((Analytics.ECONOMY :: any)[flowId], `{path}: unknown flow {flowId}`)
			seenFlows[flowId] = true
		end
	end
	for _, event in wanted.events do
		expect.truthy(seenEvents[event], `{event} is logged`)
	end
	for _, flowId in wanted.flows do
		expect.truthy(seenFlows[flowId], `{flowId} is logged`)
	end
end

tests["a failed pass check retries on the Config backoff, keeps going at the last interval, and stops when the player leaves"] = function()
	local code = source.codeOnly(source.read(PURCHASE))
	local body = source.functionBody(code, "checkPass") or ""
	expect.truthy(string.find(body, "while player%.Parent == Players"), "stops when the player leaves")
	expect.truthy(string.find(body, "Economy%.passCheckDelay%(retry%)"), "delay comes from Config via Economy")
	expect.truthy(string.find(body, "task%.wait%(delay%)"))
	expect.truthy(string.find(body, "schedule%[#schedule%]"), "past the schedule it repeats the last interval")
	expect.truthy(not string.find(body, "warn%("), "no giving up")
	expect.truthy(not string.find(body, "delay == nil"), "no giving up")
	expect.truthy(string.find(body, "PassCheckRetrySeconds"), "Studio override")
	local retryHook = string.match(body, "if RunService:IsStudio%(%) then.-PassCheckRetrySeconds")
	expect.truthy(retryHook, "the override is Studio only")
	local studio = source.functionBody(code, "ownsPassAsync") or ""
	expect.truthy(string.find(studio, "RunService:IsStudio%(%)"), "the failure hook is Studio only")
end

return tests
