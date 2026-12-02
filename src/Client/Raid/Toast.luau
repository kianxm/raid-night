--!strict
--[[
	Toast (owner: ui agent): one short message for the raid screens (refusals, revenge status).
	Its own ScreenGui above the other raid screens, top-center. Display only. While a panel is open
	it sits at the bottom centre instead, so it never covers a panel's title ribbon (fixlist 54).
	A long message gets a wider, two-line toast.
]]

local Players = game:GetService("Players")

local Ui = require(script.Parent:WaitForChild("Ui"))
local PadNav = require(script.Parent.Parent:WaitForChild("Ui"):WaitForChild("PadNav"))

local SECONDS = 4
local LONG = 34 -- characters: past this the toast is wider and two lines tall

local Toast = {}

local holder: Frame? = nil
local text: TextLabel? = nil
local token = 0

local function build()
	local gui = Ui.screenGui("RaidToast", 9, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local frame = Ui.panel(gui, "Toast", UDim2.fromOffset(300, 44), UDim2.new(0.5, 0, 0, 10))
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Visible = false
	local label = Ui.label(frame, Ui.DISPLAY, 20, Ui.COLOR.gold)
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.fromOffset(8, 4)
	holder, text = frame, label
end

function Toast.show(message: string, seconds: number?)
	if not holder then
		build()
	end
	local frame, label = holder :: Frame, text :: TextLabel
	token += 1
	local mine = token
	label.Text = message
	local long = #message > LONG
	frame.Size = if long then UDim2.fromOffset(380, 62) else UDim2.fromOffset(300, 44)
	if PadNav.anyOpen() then
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.new(0.5, 0, 1, -4)
	else
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.new(0.5, 0, 0, 10)
	end
	frame.Visible = true
	task.delay(seconds or SECONDS, function()
		if mine == token then
			frame.Visible = false
		end
	end)
end

return Toast
