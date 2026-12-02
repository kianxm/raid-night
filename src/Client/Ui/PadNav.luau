--!strict
--[[
	PadNav (owner: ui agent): gamepad focus for every panel. A panel registers its frame (and how to
	close it). While the last input was a gamepad, a panel that opens puts the selection on its first
	button, a panel that closes lets go of it, and ButtonB closes the topmost open panel. Buttons are
	ordinary Selectable GuiButtons, so the thumbstick and D-pad move the highlight (Theme.selectionImage)
	and ButtonA presses. Display only: every action still goes through the same server request.
]]

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local PadNav = {}

type Entry = { frame: GuiObject, close: (() -> ())?, exclusive: boolean }
local entries: { Entry } = {}
local order = 0

local Theme = require(script.Parent:WaitForChild("Theme"))

local function onPad(): boolean
	local mode = Theme.studioInputMode() -- Studio-only test override
	if mode then
		return mode == "Gamepad"
	end
	local t = UserInputService:GetLastInputType()
	return t.Name:sub(1, 7) == "Gamepad"
end
PadNav.isPad = onPad

local function shown(obj: GuiObject, root: GuiObject): boolean
	local node: Instance? = obj
	while node and node ~= root.Parent do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return true
end

-- First visible, selectable button under `root`, in layout order (left to right, top to bottom).
function PadNav.firstButton(root: GuiObject): GuiButton?
	local best: GuiButton? = nil
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") and d.Selectable and d.Active and shown(d, root) then
			local b = best
			if
				b == nil
				or d.AbsolutePosition.Y < b.AbsolutePosition.Y - 4
				or (
					math.abs(d.AbsolutePosition.Y - b.AbsolutePosition.Y) <= 4
					and d.AbsolutePosition.X < b.AbsolutePosition.X
				)
			then
				best = d
			end
		end
	end
	return best
end

function PadNav.select(root: GuiObject)
	local first = PadNav.firstButton(root)
	if first then
		GuiService.SelectedObject = first
	end
end

-- Fires `fn` when the last input type switches between gamepad and the rest (key and pad labels follow it).
function PadNav.onInputKind(fn: (pad: boolean) -> ())
	local last = onPad()
	UserInputService.LastInputTypeChanged:Connect(function()
		local now = onPad()
		if now ~= last then
			last = now
			fn(now)
		end
	end)
	-- Studio test override (StudioInputMode) changing during Play.
	if game:GetService("RunService"):IsStudio() then
		game:GetService("ReplicatedStorage"):GetAttributeChangedSignal("StudioInputMode"):Connect(function()
			last = onPad()
			fn(last)
		end)
	end
end

local openListeners: { (boolean) -> () } = {}

local function open(): Entry?
	local top: Entry? = nil
	for _, e in entries do
		if e.frame.Visible then
			top = e
		end
	end
	return top
end

-- True while any registered panel is showing.
function PadNav.anyOpen(): boolean
	return open() ~= nil
end

-- True while a registered panel other than `frame` is showing.
function PadNav.anyOpenExcept(frame: GuiObject): boolean
	for _, e in entries do
		if e.frame ~= frame and e.frame.Visible then
			return true
		end
	end
	return false
end

-- Fires `fn(anyOpen)` whenever a registered panel is shown or hidden (the feed card hides under panels).
function PadNav.onOpenChanged(fn: (boolean) -> ())
	table.insert(openListeners, fn)
end

local function closeEntry(e: Entry)
	if e.close then
		e.close()
	end
	if e.frame.Visible then
		e.frame.Visible = false
	end
end

-- Closes every exclusive panel except `keep` (a panel is opening, or a raid has started).
function PadNav.closeExclusive(keep: GuiObject?)
	for _, e in entries do
		if e.exclusive and e.frame ~= keep and e.frame.Visible then
			closeEntry(e)
		end
	end
end

-- Registers a panel. `close` hides it the proper way (defaults to Visible = false). `exclusive` panels
-- (the menu screens, Egg odds, Raid portal, Raid Log, the Report card) never stack: showing one closes
-- the others, and a raid start closes them all (fixlist 21, 44).
function PadNav.register(frame: GuiObject, close: (() -> ())?, exclusive: boolean?)
	table.insert(entries, { frame = frame, close = close, exclusive = exclusive == true })
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible and exclusive == true then
			PadNav.closeExclusive(frame)
		end
		local any = open() ~= nil
		for _, fn in openListeners do
			fn(any)
		end
		if frame.Visible then
			if onPad() then
				task.spawn(function()
					-- Lists lay out first and some panels reveal their button late (the hatch popup's
					-- "Nice!"), so look for up to 3 s.
					for _ = 1, 30 do
						task.wait(0.1)
						if not frame.Visible or not onPad() then
							return
						end
						if PadNav.firstButton(frame) then
							PadNav.select(frame)
							return
						end
					end
				end)
			end
		else
			local sel = GuiService.SelectedObject
			if sel and sel:IsDescendantOf(frame) then
				GuiService.SelectedObject = nil
			end
		end
	end)
end

function PadNav.start()
	order += 1
	local player = game:GetService("Players").LocalPlayer
	player:GetAttributeChangedSignal("RaidHudActive"):Connect(function()
		if player:GetAttribute("RaidHudActive") == true then
			PadNav.closeExclusive(nil)
		end
	end)
	-- ButtonB: close the topmost open panel; with none open, drop the selection and pass the press on.
	ContextActionService:BindActionAtPriority("RaidNight_PadBack", function(_, state)
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		local e = open()
		if e then
			if e.close then
				e.close()
			else
				e.frame.Visible = false
			end
			return Enum.ContextActionResult.Sink
		end
		if GuiService.SelectedObject then
			GuiService.SelectedObject = nil
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
end

return PadNav
