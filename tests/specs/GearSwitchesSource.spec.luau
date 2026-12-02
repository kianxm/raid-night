--!strict
--[[
	Source guards for the Studio-only gear switch overrides (review 10, should-fix 1). No Studio
	needed. They pin that an override can never act in a live server:
	  - GearSwitches.active() keeps `RunService:IsStudio() and`.
	  - GearSwitches.set( is called only inside Gear.luau's testHook.
	  - IncomeService honours the override for purchases only on Memory persistence.
	  - Async charges fill from one place, at raid start.
]]

local fs = require("@lune/fs")
local expect = require("../lib/expect")

local tests: { [string]: () -> () } = {}

local function codeOnly(source: string): string
	source = string.gsub(source, "%-%-%[(=*)%[.-%]%1%]", "")
	source = string.gsub(source, "%-%-[^\n]*", "")
	return source
end

local function count(haystack: string, needle: string): number
	local n, at = 0, 1
	while true do
		local first, last = string.find(haystack, needle, at, true)
		if not first then
			return n
		end
		n += 1
		at = last + 1
	end
end

local function listLuau(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = `{dir}/{name}`
		if fs.isDir(path) then
			listLuau(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
end

tests["GearSwitches.active() requires Studio"] = function()
	local code = codeOnly(fs.readFile("src/Server/Raid/GearSwitches.luau"))
	local first = string.find(code, "function GearSwitches.active()", 1, true)
	expect.truthy(first, "active() found")
	local body = string.sub(code, first :: number, string.find(code, "\nend\n", first :: number) :: number)
	expect.truthy(string.find(body, "return RunService:IsStudio() and", 1, true), "Studio check kept")
end

tests["GearSwitches.set( is called only inside Gear.luau's testHook"] = function()
	local files: { string } = {}
	listLuau("src", files)
	for _, path in files do
		if path ~= "src/Server/Raid/GearSwitches.luau" and path ~= "src/Server/Raid/Gear.luau" then
			expect.eq(count(codeOnly(fs.readFile(path)), "GearSwitches.set("), 0, `{path} sets a switch`)
		end
	end
	local gear = codeOnly(fs.readFile("src/Server/Raid/Gear.luau"))
	expect.eq(count(gear, "GearSwitches.set("), 1, "one call in Gear.luau")
	local hookStart = string.find(gear, "local function testHook", 1, true)
	expect.truthy(hookStart, "testHook found")
	local hookEnd = string.find(gear, "\nend\n", hookStart :: number, true) :: number
	local at = string.find(gear, "GearSwitches.set(", 1, true) :: number
	expect.truthy(at > (hookStart :: number) and at < hookEnd, "and it is inside testHook")
end

tests["purchase overrides count only on Memory persistence"] = function()
	local code = codeOnly(fs.readFile("src/Server/Services/IncomeService.luau"))
	expect.truthy(
		string.find(
			code,
			'if DataService.persistence() == "Memory" then GearSwitches.effective() else Config.Gear',
			1,
			true
		),
		"override honoured only on Memory"
	)
end

tests["async charges fill once, at raid start"] = function()
	local gear = codeOnly(fs.readFile("src/Server/Raid/Gear.luau"))
	expect.eq(count(gear, "GearRules.asyncCharges("), 1, "one place computes charges")
	local async = codeOnly(fs.readFile("src/Server/Raid/AsyncRaid.luau"))
	expect.eq(count(async, "Gear.fillCharges"), 1, "AsyncRaid fills them")
end

return tests
