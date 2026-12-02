--!strict
--[[
	MenuController (owner: ui agent): the left-edge menu stack (icon-over-label buttons) and the one-modal-at-a-time host.
	Screens register themselves; the strip sits in the middle of the left edge, clear of the thumbstick.
	Each screen gets a modal body to fill and returns a `refresh` called when it opens and
	whenever the den state changes while open.
]]

local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Ui = require(Client:WaitForChild("Raid"):WaitForChild("Ui"))
local HudLayout = require(Client:WaitForChild("Hud"):WaitForChild("HudLayout"))
local Theme = Ui.theme
local PadNav = require(Client:WaitForChild("Ui"):WaitForChild("PadNav"))
local Audio = require(Client:WaitForChild("Sound"):WaitForChild("Audio"))
local DenController = require(script.Parent:WaitForChild("DenController")) :: any

local MenuController = {}

export type Screen = {
	id: string,
	label: string, -- already localized
	color: Color3,
	title: string,
	build: (body: ScrollingFrame) -> () -> (),
	noButton: boolean?, -- true: the screen has its own opener (the night event pill), so no stack button or gear
}

local gui: ScreenGui
local gearButton: TextButton? = nil
local strip: Frame
local screens: { [string]: { frame: Frame, refresh: () -> () } } = {}
local current: string? = nil
local listeners: { (boolean) -> () } = {}

local function setCurrent(id: string?)
	current = id
	for _, fn in listeners do
		fn(id ~= nil)
	end
end

-- Called with true when a screen opens and false when none is open.
function MenuController.onChanged(fn: (boolean) -> ())
	table.insert(listeners, fn)
end

function MenuController.close()
	if current then
		screens[current].frame.Visible = false
		setCurrent(nil)
	end
end

-- The id of the screen that is open, or nil.
function MenuController.currentId(): string?
	return current
end

-- A panel key: opens the screen, or closes it when it is already the one showing.
function MenuController.toggle(id: string)
	if current == id then
		MenuController.close()
	else
		MenuController.show(id)
	end
end

function MenuController.show(id: string)
	MenuController.close()
	local entry = screens[id]
	if entry then
		entry.refresh()
		entry.frame.Visible = true
		Ui.pop(entry.frame)
		Audio.play("uiClick")
		setCurrent(id)
	end
end

-- Stack slots (F24): Raid, Shop, Critters, Den, Raid Log; Settings is the round gear beside the Glow pill.
local STACK_COUNT = 5
MenuController.STACK_COUNT = STACK_COUNT -- other HUD pieces (the night event pill) lay out against the same group
local STACK: { [string]: { slot: number, color: Color3, icon: string } } = {
	Raid = { slot = 1, color = Theme.color.raid, icon = "mask" },
	Shop = { slot = 2, color = Theme.color.go, icon = "storefront" },
	Bag = { slot = 3, color = Theme.color.info, icon = "paw" },
	Den = { slot = 4, color = Theme.color.info, icon = "house" },
	RaidLog = { slot = 5, color = Theme.color.revenge, icon = "scroll" },
}
local buttons: { [string]: TextButton } = {}
local desktopMode = false

local function fit()
	if not gui then
		return
	end
	local view = gui.AbsoluteSize
	local g = HudLayout.leftGroup(if desktopMode then "desktop" else "phone", view.X, view.Y, STACK_COUNT)
	strip.Position = UDim2.fromOffset(g.left, g.top)
	strip.Size = UDim2.fromOffset(g.stackW, g.stackH)
	for id, b in buttons do
		local cell = g.cells[STACK[id].slot]
		b.Position = UDim2.fromOffset(cell.x, cell.y)
		b.Size = UDim2.fromOffset(cell.w, cell.h)
	end
	if gearButton then
		gearButton.Position = UDim2.fromOffset(g.gear.x, g.gear.y)
		gearButton.Size = UDim2.fromOffset(g.gear.w, g.gear.h)
	end
end

-- A real tap target in the left stack: an Active TextButton (44 px or more) with nothing
-- transparent over it. `id` is Raid, Shop, Bag, Den or RaidLog; `label` is already localized.
-- The first stack button (Raid), where the D-pad Left shortcut puts the gamepad selection.
function MenuController.firstButton(): TextButton?
	return buttons.Raid
end

function MenuController.stackButton(id: string, label: string): TextButton
	local def = STACK[id]
	local b = Theme.iconButton(strip, id .. "Button", label, def.color, def.icon, UDim2.fromOffset(60, 60))
	b.LayoutOrder = def.slot
	buttons[id] = b
	local key = HudLayout.KEYS.stack[id]
	if key then
		Theme.keyBadge(b, key)
	end
	fit()
	return b
end

function MenuController.register(screen: Screen)
	local frame, body, closeButton = Ui.modal(gui, screen.id, screen.title, screen.color)
	closeButton.Activated:Connect(MenuController.close)
	PadNav.register(frame, MenuController.close, true)
	screens[screen.id] = { frame = frame, refresh = screen.build(body) }

	if screen.noButton == true then
		return
	end
	local b: TextButton
	if STACK[screen.id] then
		b = MenuController.stackButton(screen.id, screen.label)
	else
		-- Settings: a round gear on the Glow pill's row (HudLayout.leftGroup), inside the safe area so
		-- it is an ordinary tap target (the top bar strip is not).
		b = Theme.iconButton(
			gui,
			screen.id .. "Button",
			"",
			Theme.color.disabled,
			"gear",
			UDim2.fromOffset(44, 44),
			true
		)
		gearButton = b
		fit()
	end
	b.Activated:Connect(function()
		if current == screen.id then
			MenuController.close()
		else
			MenuController.show(screen.id)
		end
	end)
end

function MenuController.start()
	gui = Ui.screenGui("Menu", 3, Players.LocalPlayer:WaitForChild("PlayerGui"))
	strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.Active = false
	strip.Parent = gui
	desktopMode = HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled()) == "desktop"
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	DenController.onChanged(function()
		if current then
			screens[current].refresh()
		end
	end)
end

return MenuController
