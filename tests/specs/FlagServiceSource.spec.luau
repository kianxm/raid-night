--!strict
--[[
	FlagService source guards (F22): Lune cannot run the service, so these read the text.
	  - Only FlagService reads Config.Flags or ConfigService in src/Server (every file).
	  - Shared and Client never mention FlagService; Net declares no flag remote.
	  - FlagService creates no remote; every GetAttribute is behind IsStudio().
	  - GetConfigAsync and Refresh run under pcall; UpdateAvailable is connected.
	  - Main starts FlagService first.
]]

local fs = require("@lune/fs")
local expect = require("../lib/expect")
local source = require("../lib/source")

local tests = {}

-- Every .luau file under a repo-relative directory.
local function files(relative: string, out: { string }): { string }
	local root = string.match(debug.info(1, "s"), "^(.*)[/\\]tests[/\\]specs[/\\][^/\\]+$") :: string
	for _, entry in fs.readDir(`{root}/{relative}`) do
		local path = `{relative}/{entry}`
		if fs.isDir(`{root}/{path}`) then
			files(path, out)
		elseif string.match(entry, "%.luau$") then
			table.insert(out, path)
		end
	end
	return out
end

local SERVICE = "src/Server/Services/FlagService.luau"

tests["only FlagService reads Config.Flags or ConfigService under src/Server"] = function()
	local all = files("src/Server", {})
	expect.truthy(#all > 10, "found the server files")
	for _, path in all do
		if path ~= SERVICE then
			local code = source.codeOnly(source.read(path))
			expect.falsy(string.find(code, "Config.Flags", 1, true), `{path} reads Config.Flags`)
			expect.falsy(string.find(code, "ConfigService", 1, true), `{path} touches ConfigService`)
		end
	end
end

tests["Shared and Client never mention FlagService; Net names no flag"] = function()
	for _, dir in { "src/Shared", "src/Client" } do
		for _, path in files(dir, {}) do
			local code = source.codeOnly(source.read(path))
			expect.falsy(string.find(code, "FlagService", 1, true), `{path} mentions FlagService`)
		end
	end
	local net = source.codeOnly(source.read("src/Shared/Net.luau"))
	expect.falsy(string.find(string.lower(net), "flag", 1, true), "Net declares nothing about flags")
end

tests["FlagService creates no remote"] = function()
	local code = source.codeOnly(source.read(SERVICE))
	for _, word in { "RemoteEvent", "RemoteFunction", "BindableFunction", "OnServerInvoke", "OnServerEvent" } do
		expect.falsy(string.find(code, word, 1, true), word)
	end
end

tests["every GetAttribute sits in a function that checks IsStudio()"] = function()
	local code = source.codeOnly(source.read(SERVICE))
	local from = 1
	local seen = 0
	while true do
		local at = string.find(code, "GetAttribute", from, true)
		if at == nil then
			break
		end
		seen += 1
		local before = string.sub(code, 1, at)
		local fnStart = 1
		for position in string.gmatch(before, "()\nlocal function") do
			fnStart = math.max(fnStart, position :: number)
		end
		for position in string.gmatch(before, "()\nfunction") do
			fnStart = math.max(fnStart, position :: number)
		end
		expect.truthy(string.find(string.sub(before, fnStart), "IsStudio()", 1, true), "GetAttribute without IsStudio")
		from = at + 1
	end
	expect.truthy(seen >= 3, "found the attribute reads")
end

tests["GetConfigAsync and Refresh run under pcall, UpdateAvailable is connected"] = function()
	local code = source.codeOnly(source.read(SERVICE))
	-- doFetch is only ever called through pcall.
	expect.truthy(string.find(code, "pcall(doFetch)", 1, true), "doFetch under pcall")
	local _, uses = string.gsub(code, "doFetch", "")
	expect.eq(uses, 2, "doFetch appears only as its definition and the pcall")
	local refreshes = 0
	for position in string.gmatch(code, "()Refresh%(") do
		refreshes += 1
		expect.truthy(string.find(string.sub(code, position - 40, position), "pcall", 1, true), "Refresh under pcall")
	end
	expect.truthy(refreshes >= 2, "Refresh found")
	expect.truthy(string.find(code, "UpdateAvailable:Connect", 1, true), "UpdateAvailable connected")
	expect.truthy(string.find(code, "pcall(pollTick)", 1, true), "poll tick under pcall")
end

tests["Main starts FlagService first"] = function()
	local main = source.read("src/Server/Main.server.luau")
	local flagAt = string.find(main, '"FlagService"', 1, true)
	local dataAt = string.find(main, '"DataService"', 1, true)
	expect.truthy(flagAt ~= nil and dataAt ~= nil and (flagAt :: number) < (dataAt :: number), "order")
end

return tests
