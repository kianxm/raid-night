--!strict
--[[
	Source guards for F13's Studio hook (Lune cannot run server code): the hook exists only in
	Studio, the override is written only by it, and with the override on no HTTP call and no
	DataStore write can happen.
]]

local expect = require("../lib/expect")
local source = require("../lib/source")
local Config = require("../../src/Shared/Config")

local NOTIFY = "src/Server/Services/NotificationService.luau"

local tests = {}

tests["the hook is built only in Studio, once"] = function()
	local code = source.codeOnly(source.read(NOTIFY))
	local install = source.functionBody(code, "installTestHook") or ""
	expect.truthy(
		string.find(install, "^function installTestHook%(%)%s*if not RunService:IsStudio%(%) then%s*return%s*end"),
		"early return first"
	)
	local guardAt = string.find(install, "RunService:IsStudio%(%)")
	local bindableAt = string.find(install, "Instance%.new")
	expect.truthy(guardAt and bindableAt and guardAt < bindableAt, "guard before the hook is built")
	expect.truthy(string.find(install, 'bindable%.Name = "NotificationTestHook"'), "hook name")
	expect.eq(select(2, string.gsub(code, "installTestHook%(%)", "")), 2, "defined once, called once")
end

tests["the flag override is written only by setFlag, behind IsStudio"] = function()
	local code = source.codeOnly(source.read(NOTIFY))
	local setFlag = source.functionBody(code, "setFlag") or ""
	expect.truthy(
		string.find(setFlag, "^function setFlag%(value: any%): string%s*if not RunService:IsStudio%(%)"),
		"guard"
	)
	expect.eq(select(2, string.gsub(code, "studio%.flag = ", "")), 3, "only setFlag's three assignments")
	expect.eq(select(2, string.gsub(setFlag, "studio%.flag = ", "")), 3, "all inside setFlag")
end

tests["with the override on, a send is recorded and never reaches HTTP or the DataStore"] = function()
	local code = source.codeOnly(source.read(NOTIFY))
	local post = source.functionBody(code, "postNotification") or ""
	local shortAt = string.find(post, "if %(recordOnly or studio%.flag == true%) and RunService:IsStudio%(%) then")
	local httpAt = string.find(post, "RequestAsync", 1, true)
	local secretAt = string.find(post, "GetSecret", 1, true)
	expect.truthy(shortAt and httpAt and secretAt, "short-circuit, secret and HTTP found")
	expect.truthy((shortAt :: number) < (secretAt :: number), "recorded before the key is read")
	expect.truthy((shortAt :: number) < (httpAt :: number), "recorded before HTTP")
	local active = source.functionBody(code, "activeStore") or ""
	expect.truthy(string.find(active, "if studio%.flag == true then%s*return nil"), "memory only while on")
	expect.eq(select(2, string.gsub(code, "RequestAsync", "")), 1, "one HTTP call site")
end

tests["OpenRevenge is pushed only after checkLaunch passes, and only when the flag is on"] = function()
	local code = source.codeOnly(source.read(NOTIFY))
	local body = source.functionBody(code, "NotificationService.deliverLaunch") or ""
	local flagAt = string.find(body, "if not enabled%(%) then")
	local checkAt = string.find(body, "NotificationService%.checkLaunch")
	local fireAt = string.find(body, "event:FireClient%(player, raidId%)")
	expect.truthy(flagAt and checkAt and fireAt, "all three present")
	expect.truthy((flagAt :: number) < (checkAt :: number) and (checkAt :: number) < (fireAt :: number), "order")
	expect.eq(select(2, string.gsub(code, "openRevengeEvent:FireClient", "")), 0, "no other send path")
	expect.eq(select(2, string.gsub(code, "event:FireClient%(player, raidId%)", "")), 1, "one push site")
end

tests["events queue per user, and notification_join is tracked only after a verified launch"] = function()
	local code = source.codeOnly(source.read(NOTIFY))
	local lock = source.functionBody(code, "withLock") or ""
	expect.truthy(string.find(lock, "table%.insert%(queue, fn%)"), "overlaps wait their turn")
	expect.truthy(not string.find(lock, "busy"), "no drop-on-busy")
	expect.eq(select(2, string.gsub(code, 'track%("notification_join"', "")), 1, "one join track")
	local deliver = source.functionBody(code, "NotificationService.deliverLaunch") or ""
	local checkAt = string.find(deliver, "NotificationService%.checkLaunch")
	local trackAt = string.find(deliver, 'track%("notification_join"')
	expect.truthy(checkAt and trackAt and checkAt < trackAt, "tracked after the check")
	expect.truthy(string.find(deliver, "return false, reason") ~= nil, "refusals return before the track")
	local fromData = source.functionBody(code, "raidIdFromJoinData") or ""
	expect.truthy(not string.find(fromData, "track%("), "launchRaidId stays a pure read")
end

tests["Config.Flags.notifications stays false"] = function()
	expect.eq(Config.Flags.notifications, false, "Config.Flags.notifications")
end

return tests
