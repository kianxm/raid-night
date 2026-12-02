--!strict
--[[
	HudLayout (owner: ui agent): pure layout math for the redesigned den HUD (P2.13a). No Roblox
	APIs, so it is tested in Lune. Phone landscape (Main.dc.html, 932x430) vs PC (DeskMain.dc.html,
	1440x900) is chosen from input devices, never from screen size alone: a tablet with touch is a
	phone layout, a small PC window is still the PC layout (the same groups, roomier).
]]

local HudLayout = {}

export type Mode = "phone" | "desktop"

-- Key shortcuts in slot order (no on-screen hotbar since F24). Keys 1-5 are the den actions (Collect is the in-world prompt, per the PC canvas note); Lockdown sits apart on Q.
export type Slot = { action: string, keyName: string, keyLabel: string, apart: boolean }

HudLayout.SLOTS = {
	{ action = "eggs", keyName = "One", keyLabel = "1", apart = false },
	{ action = "raid", keyName = "Two", keyLabel = "2", apart = false },
	{ action = "shop", keyName = "Three", keyLabel = "3", apart = false },
	{ action = "critters", keyName = "Four", keyLabel = "4", apart = false },
	{ action = "defenses", keyName = "Five", keyLabel = "5", apart = false },
	{ action = "lockdown", keyName = "Q", keyLabel = "Q", apart = true },
} :: { Slot }

-- Other PC keys, shown on the buttons on PC only. Collect and Buy Egg have a key besides the in-world
-- prompts (E at the jar, F to steal); gear keys are fixed per gear so a key never changes meaning when
-- gear is bought. `stack` is the left menu stack (Raid Log has no key).
HudLayout.KEYS = {
	collect = "R",
	buyEgg = "G",
	gear = { grapple = "Z", smoke = "X", decoy = "C", speedCoil = "V", lockpick = "B" } :: { [string]: string },
	stack = { Raid = "2", Shop = "3", Bag = "4", Den = "5", RaidLog = "L" } :: { [string]: string },
	event = "M", -- the night event panel (only while an event runs)
}

-- Gamepad map (the core loop): X is the world prompt (jar, steal; the Roblox default), the rest are
-- here. Names are Enum.KeyCode names. D-pad Up/Right/Down, R2, L2 use owned gear slots 1-5 in bar order (the lockpick is off in Config, so slot 5 is only bound when it is on).
HudLayout.PAD = {
	collect = "ButtonL1",
	buyEgg = "ButtonY",
	raid = "ButtonR1",
	menu = "DPadLeft",
	gear = { "DPadUp", "DPadRight", "DPadDown", "ButtonR2", "ButtonL2" } :: { string },
	gearGlyph = { "Up", "Right", "Down", "R2", "L2" } :: { string }, -- shown on the gear buttons while a pad is the last input
	back = "ButtonB",
}

-- Any touch device gets the phone layout; the PC keybinds (1-5, Q) need a keyboard and no touch.
function HudLayout.mode(touchEnabled: boolean, keyboardEnabled: boolean): Mode
	if keyboardEnabled and not touchEnabled then
		return "desktop"
	end
	return "phone"
end

HudLayout.PHONE = {
	inset = 10, -- screen-edge inset; tighter than space-4 so the thumb zones stay free on 852 px phones
	glowHeight = 76,
	glowMinWidth = 190,
	glowMaxWidth = 280,
	chipY = 86, -- protection chip, under the Glow panel (8 + 76 + 2)
	stripY = 114, -- top of the left menu stack's area, under the chip (chip is 26 tall)
	stackBottomReserve = 96, -- bottom-left kept clear for the thumbstick
}

HudLayout.DESKTOP = {
	inset = 16,
	stackTop = 220, -- the left stack starts below Roblox's chat window
	glowHeight = 104,
	glowWidth = 300,
}

-- The right-hand action column (phone) and the cell size of the left menu stack.
HudLayout.COLUMN_WIDTH = 130
HudLayout.COLUMN_MARGIN = 12
HudLayout.STACK_CELL_W = 84
HudLayout.STACK_GAP = 4
HudLayout.TAP_MIN = 44 -- smallest comfortable touch height

-- The storage bar turns gold when full (StorageFull.dc.html); otherwise Glow-cyan.
function HudLayout.storageTone(share: number): "full" | "normal"
	return if share >= 1 then "full" else "normal"
end

export type Cell = { x: number, y: number, w: number, h: number }
export type Group = {
	unit: number, -- side of a square menu button
	gap: number,
	cols: number,
	rows: number,
	left: number, -- x of the stack and the pill
	top: number, -- y of the stack
	stackW: number,
	stackH: number,
	cells: { Cell }, -- one per button, relative to (left, top); phone: the first spans both columns
	pill: Cell, -- the Glow counter, absolute
	gear: Cell, -- the Settings gear: a round button right of the pill, on its row, absolute
	bottom: number, -- y of the group's bottom edge
}

-- The left menu group (F24): a stack of square icon buttons in the middle of the left edge with the
-- Glow counter pill directly under it, and the Settings gear on the pill's row (never in the top bar:
-- the Roblox top bar swallows taps and a tester cannot reach it). Phone: two columns, the first button (Raid) spans both, then
-- pairs (3 rows for 5 buttons). PC: one column. `unit` is 0.17 H (56 to 84) and shrinks to fit
-- between a top margin (PC: below Roblox's chat) and a bottom reserve (the thumbstick), never
-- below the 44 px tap size. The group is centred between those two limits. Pure.
function HudLayout.leftGroup(mode: Mode, _viewW: number, viewH: number, count: number): Group
	local desktop = mode == "desktop"
	-- A short PC window (801x413) has no room for one column below the chat: it takes the phone's
	-- two-column geometry so the stack, the Glow pill and the gear stay on screen (fixlist 22).
	local tall = desktop and viewH >= 600
	local inset = if desktop then HudLayout.DESKTOP.inset else HudLayout.PHONE.inset
	local topLimit = if tall then HudLayout.DESKTOP.stackTop else 6
	local bottomLimit = viewH - (if tall then 110 else HudLayout.PHONE.stackBottomReserve)
	local gap = math.max(4, math.floor(0.02 * viewH + 0.5))
	local pillH = math.clamp(math.floor(0.11 * viewH), 38, 56)
	local cols = if tall then 1 else 2
	local n = math.max(1, count)
	local rows = if tall then n else 1 + math.ceil((n - 1) / 2)
	local unit = math.clamp(math.floor(0.17 * viewH), 56, 84)
	local function total(u: number): number
		return rows * u + (rows - 1) * gap + gap + pillH
	end
	while unit > HudLayout.TAP_MIN and total(unit) > bottomLimit - topLimit do
		unit -= 1
	end
	local stackW = cols * unit + (cols - 1) * gap
	local stackH = rows * unit + (rows - 1) * gap
	local groupH = total(unit)
	local top =
		math.clamp((topLimit + bottomLimit) / 2 - groupH / 2, topLimit, math.max(topLimit, bottomLimit - groupH))
	top = math.floor(top)
	local cells: { Cell } = {}
	for i = 1, n do
		if tall then
			cells[i] = { x = 0, y = (i - 1) * (unit + gap), w = unit, h = unit }
		elseif i == 1 then
			cells[i] = { x = 0, y = 0, w = stackW, h = unit }
		else
			local j = i - 2
			cells[i] = { x = (j % 2) * (unit + gap), y = (1 + j // 2) * (unit + gap), w = unit, h = unit }
		end
	end
	local pillW = math.max(stackW, 140)
	local gearSize = math.max(HudLayout.TAP_MIN, pillH)
	local pillY = top + stackH + gap
	return {
		unit = unit,
		gap = gap,
		cols = cols,
		rows = rows,
		left = inset,
		top = top,
		stackW = stackW,
		stackH = stackH,
		cells = cells,
		pill = { x = inset, y = pillY, w = pillW, h = pillH },
		gear = {
			x = inset + pillW + gap + 2,
			y = pillY + math.floor((pillH - gearSize) / 2),
			w = gearSize,
			h = gearSize,
		},
		bottom = top + groupH,
	}
end

-- The night event pill (F23): on the Glow pill's row, right of the Settings gear, level with the gear
-- and as tall as it. Inside the left group's bounds (above the thumbstick reserve), so the top left and
-- both bottom corners stay clear. `viewW` bounds the width on a very narrow screen. Pure.
function HudLayout.eventPill(g: Group, viewW: number): Cell
	local x = g.gear.x + g.gear.w + g.gap + 2
	local w = math.clamp(math.floor(0.2 * viewW), 140, 190)
	return { x = x, y = g.gear.y, w = w, h = g.gear.h }
end

-- True when two rects (x, y, w, h) share any area. Used to keep the event pill off a card.
function HudLayout.overlaps(a: Cell, b: Cell): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

export type Column = {
	width: number,
	btn: number, -- height of each action button
	well: number, -- height of the odds well
	gap: number,
	reserve: number, -- px kept clear under the column (the jump button on phone)
	compact: boolean, -- odds as tier letters, two per row; else tier words, one per row
}

-- The right action column (F24): wide chunky buttons 0.22 W wide (150 to 220) and 0.15 H tall (52
-- to 72), with the odds well on top. Buttons shrink (never below the 44 px tap size) until `buttons`
-- of them plus the well fit above the reserve. Pure.
function HudLayout.actionColumn(mode: Mode, viewW: number, viewH: number, buttons: number): Column
	local desktop = mode == "desktop"
	local reserve = if desktop then 24 else 100
	local compact = viewH < 600
	local gap = if compact then 4 else 8
	local well = if compact then 63 else 124
	local width = math.clamp(math.floor(0.22 * viewW), 150, 220)
	local btn = math.clamp(math.floor(0.15 * viewH), 52, 72)
	local room = viewH - reserve - 8
	while btn > HudLayout.TAP_MIN and well + buttons * btn + buttons * gap > room do
		btn -= 1
	end
	-- Still too tall at the tap-size floor (4 buttons at 801x413): the odds well gives up height rather than
	-- sliding under the Lockdown / Grab card above it. The "Odds" tag hangs 4 px over the well's top edge.
	while compact and well > 50 and well + buttons * btn + buttons * gap + 4 > room do
		well -= 1
	end
	return { width = width, btn = btn, well = well, gap = gap, reserve = reserve, compact = compact }
end

export type Band = { left: number, right: number, center: number, width: number }

-- The free strip along the top, centred on the screen (the Glow counter moved under the left
-- stack, so the top left is empty): at most half the width, and narrower when the left group or the
-- action column would be in the way. Hint, carried-critter pill, timer and toasts all centre in it.
function HudLayout.topBand(mode: Mode, viewWidth: number): Band
	local inset = if mode == "desktop" then HudLayout.DESKTOP.inset else HudLayout.PHONE.inset
	local leftEdge = inset + 140 + 8
	local rightEdge = HudLayout.COLUMN_MARGIN + math.clamp(math.floor(0.22 * viewWidth), 150, 220) + 8
	local half = math.max(0, math.min(0.25 * viewWidth, viewWidth / 2 - leftEdge, viewWidth / 2 - rightEdge))
	local left, right = viewWidth / 2 - half, viewWidth / 2 + half
	return { left = left, right = right, center = viewWidth / 2, width = right - left }
end

-- Y of each stacked top-centre element from a base y: the carried pill, then the lockdown
-- timer (only while sealed), then toasts, each below whatever above it is showing.
function HudLayout.topStack(
	base: number,
	carrying: boolean,
	sealed: boolean
): { carryY: number, timerY: number, toastY: number }
	local step = 48
	local y = base
	local carryY = y
	if carrying then
		y += step
	end
	local timerY = y
	if sealed then
		y += step
	end
	return { carryY = carryY, timerY = timerY, toastY = y }
end

export type Popup = { heightScale: number, centerScale: number }

-- The eggs / odds panel. On phone it is 86% of the height, centred. On PC it must stay clear of
-- the bottom edge, so it takes the space between a top and bottom margin, centred in that.
function HudLayout.oddsPopup(mode: Mode, viewHeight: number): Popup
	if mode ~= "desktop" or viewHeight <= 0 then
		return { heightScale = 0.86, centerScale = 0.5 }
	end
	local top = HudLayout.DESKTOP.inset
	local bottom = viewHeight - HudLayout.DESKTOP.inset
	local height = math.clamp(math.min(0.86 * viewHeight, bottom - top), math.min(260, viewHeight), viewHeight)
	local center = math.clamp(top + (bottom - top) / 2, height / 2, viewHeight - height / 2)
	return { heightScale = height / viewHeight, centerScale = center / viewHeight }
end

export type Card = { width: number, height: number, centerY: number }

-- The "Hatch your free egg" card: as wide as the band allows (up to 340), tall enough for title,
-- odds chip and button (130 min), centred a little above the middle of the screen.
function HudLayout.eggCard(band: Band, viewHeight: number): Card
	local height = math.clamp(viewHeight - 150, 130, 150)
	return { width = math.min(340, band.width), height = height, centerY = math.floor(viewHeight * 0.5) }
end

return HudLayout
