--!strict
--[[
	Source guard (Lune cannot run DataService): the F01 Studio failure hooks must sit behind
	RunService:IsStudio(), and the injected load failure must flow into the real failure branch.
]]

local expect = require("../lib/expect")
local source = require("../lib/source")

local code = source.codeOnly(source.read("src/Server/Services/DataService.luau"))

local function count(text: string, pattern: string): number
	return select(2, string.gsub(text, pattern, ""))
end

local tests = {}

tests["StudioFailNextLoad is read only behind IsStudio"] = function()
	local body = source.functionBody(code, "consumeFailNextLoad")
	expect.truthy(body, "consumeFailNextLoad found")
	expect.truthy(string.find(body :: string, "not RunService:IsStudio%(%) or"), "IsStudio checked first")
	expect.eq(count(code, "GetAttribute%(FAIL_NEXT_LOAD_SWITCH%)"), 1, "one read of the switch")
end

tests["an injected failure takes the real kick branch"] = function()
	local body = source.functionBody(code, "onPlayerAdded")
	expect.truthy(body, "onPlayerAdded found")
	local b = body :: string
	expect.truthy(string.find(b, "consumeFailNextLoad%(%)"), "hook called")
	expect.truthy(string.find(b, "ok, session = false,"), "injected as a failed pcall")
	expect.truthy(string.find(b, "kick%(player, MESSAGE_LOAD_FAILED%)"), "same kick")
end

tests["StudioSaveNow listener is installed only inside an IsStudio block"] = function()
	local body = source.functionBody(code, "DataService.start")
	expect.truthy(body, "start found")
	expect.truthy(
		string.find(body :: string, "if RunService:IsStudio%(%) then%s*installSaveNowHook%(%)"),
		"installed behind IsStudio"
	)
	expect.eq(count(code, "GetAttributeChangedSignal%(SAVE_NOW_SWITCH%)"), 1, "connected once")
	expect.eq(count(code, "installSaveNowHook%(%)"), 2, "defined and called once")
end

return tests
