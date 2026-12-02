--!strict
--[[
	Request (owner: ui agent): fire one RemoteFunction from a menu screen. The client only asks;
	the caller shows whatever the server answered. A second tap while one is in flight is
	ignored, so a double tap never double-buys.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Request = {}

local busy: { [string]: boolean } = {}

function Request.isBusy(name: string): boolean
	return busy[name] == true
end

-- Calls `onResult(ok, result, extra)` once the server answers. ok is false when the remote is
-- missing, busy, or errored. `extra` is the server's second return value (e.g. a refusal reason).
function Request.invoke(name: string, onResult: (boolean, any, any) -> (), ...: any)
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = folder and folder:FindFirstChild(name)
	if not remote or not remote:IsA("RemoteFunction") or busy[name] then
		onResult(false, nil, nil)
		return
	end
	busy[name] = true
	local args = table.pack(...)
	task.spawn(function()
		local ok, result, extra = pcall(function()
			return (remote :: RemoteFunction):InvokeServer(table.unpack(args, 1, args.n))
		end)
		busy[name] = false
		onResult(ok, if ok then result else nil, if ok then extra else nil)
	end)
end

return Request
