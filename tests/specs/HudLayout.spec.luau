--!strict
local expect = require("../lib/expect")
local HudLayout = require("../../src/Client/Hud/HudLayout")

local tests = {}

tests["touch devices always get the phone layout"] = function()
	expect.eq(HudLayout.mode(true, false), "phone", "phone")
	expect.eq(HudLayout.mode(true, true), "phone", "touch laptop")
	expect.eq(HudLayout.mode(false, false), "phone", "gamepad only")
	expect.eq(HudLayout.mode(false, true), "desktop", "pc")
end

tests["hotbar has keys 1-5 then Q set apart"] = function()
	expect.eq(#HudLayout.SLOTS, 6, "six slots")
	for i = 1, 5 do
		expect.eq(HudLayout.SLOTS[i].keyLabel, tostring(i), `key {i}`)
		expect.eq(HudLayout.SLOTS[i].apart, false, `slot {i} together`)
	end
	expect.eq(HudLayout.SLOTS[1].action, "eggs", "key 1 opens the egg screen")
	expect.eq(HudLayout.SLOTS[6].keyLabel, "Q", "last key")
	expect.eq(HudLayout.SLOTS[6].action, "lockdown", "lockdown on Q")
	expect.eq(HudLayout.SLOTS[6].apart, true, "Q apart")
end

tests["storage bar is gold only when full"] = function()
	expect.eq(HudLayout.storageTone(0.99), "normal", "almost")
	expect.eq(HudLayout.storageTone(1), "full", "full")
end

tests["left group: phone at 801x413 is two columns, Raid spans, pill under the stack, bottom clear"] = function()
	local viewH = 355 -- 413 minus the 58 px top inset
	local g = HudLayout.leftGroup("phone", 801, viewH, 5)
	expect.eq(g.cols, 2, "two columns")
	expect.eq(g.rows, 3, "Raid row plus two pair rows")
	expect.eq(g.cells[1].w, g.stackW, "Raid spans both columns")
	expect.eq(g.cells[2].x, 0, "Shop left")
	expect.eq(g.cells[3].x, g.unit + g.gap, "Critters right")
	expect.eq(g.cells[5].y, 2 * (g.unit + g.gap), "Raid Log on the last row")
	expect.truthy(g.unit >= 56 and g.unit <= 84, "0.17 H clamped")
	expect.truthy(g.unit >= HudLayout.TAP_MIN, "tap size")
	expect.eq(g.pill.y, g.top + g.stackH + g.gap, "pill directly under the stack")
	expect.truthy(g.pill.w >= 140, "pill at least 140 wide")
	expect.truthy(g.pill.h >= 38 and g.pill.h <= 56, "pill height")
	expect.truthy(g.top >= 6, "below the top margin")
	expect.truthy(g.bottom <= viewH - HudLayout.PHONE.stackBottomReserve, "above the thumbstick zone")
end

tests["left group: PC is one column below the chat, centred in its area, bottom clear"] = function()
	local viewH = 818
	local g = HudLayout.leftGroup("desktop", 1455, viewH, 5)
	expect.eq(g.cols, 1, "one column")
	expect.eq(g.rows, 5, "five rows")
	expect.truthy(g.top >= HudLayout.DESKTOP.stackTop, "below the chat window")
	expect.truthy(g.bottom <= viewH - 110, "bottom corner clear")
	for i = 2, 5 do
		expect.eq(g.cells[i].y - g.cells[i - 1].y, g.unit + g.gap, "even spacing")
		expect.eq(g.cells[i].x, 0, "one column")
	end
end

tests["left group: a short PC window (801x413) keeps the stack, pill and gear on screen, bottom clear"] = function()
	local g = HudLayout.leftGroup("desktop", 801, 413, 5)
	expect.eq(g.cols, 2, "two columns when short")
	expect.truthy(g.top >= 6, "inside the top")
	expect.truthy(g.bottom <= 413 - HudLayout.PHONE.stackBottomReserve, "bottom corner clear")
	expect.truthy(g.pill.y + g.pill.h <= 413, "pill on screen")
	expect.truthy(g.gear.y + g.gear.h <= 413, "gear on screen")
	expect.truthy(g.unit >= HudLayout.TAP_MIN, "tap size")
end

tests["left group shrinks on a short screen but never below the tap size, and never breaks"] = function()
	local g = HudLayout.leftGroup("phone", 640, 300, 5)
	expect.truthy(g.unit >= HudLayout.TAP_MIN, "tap size floor")
	local one = HudLayout.leftGroup("phone", 801, 355, 1)
	expect.eq(one.rows, 1, "one button one row")
	local none = HudLayout.leftGroup("phone", 801, 355, 0)
	expect.eq(#none.cells, 1, "a sane frame")
end

tests["action column: 3 or 4 buttons plus the odds well fit above the jump button on a phone"] = function()
	for _, n in { 3, 4 } do
		local c = HudLayout.actionColumn("phone", 801, 355, n)
		expect.truthy(c.width >= 150 and c.width <= 220, "0.22 W clamped")
		expect.truthy(c.btn >= HudLayout.TAP_MIN, "tap size")
		expect.truthy(c.well + n * c.btn + n * c.gap <= 355 - c.reserve, `{n} buttons fit above the reserve`)
		expect.eq(c.compact, true, "phone odds are compact")
	end
	local three = HudLayout.actionColumn("phone", 801, 355, 3)
	expect.truthy(three.btn >= 52, "full height when there is room")
end

tests["action column: PC is roomy and shows tier words"] = function()
	local c = HudLayout.actionColumn("desktop", 1455, 818, 3)
	expect.eq(c.compact, false, "words")
	expect.eq(c.btn, 72, "max height")
	expect.eq(c.width, 220, "0.22 W, capped at 220")
end

tests["top band: centred on the screen, at most half the width, clear of the left group and the action column"] = function()
	for _, mode in { "phone", "desktop" } do
		local w = if mode == "phone" then 801 else 1455
		local band = HudLayout.topBand(mode :: any, w)
		expect.near(band.center, w / 2, 0.001, "centred")
		expect.truthy(band.width <= 0.5 * w + 0.001, "at most half")
		expect.truthy(band.left >= 150, "clear of the left group")
		expect.truthy(band.right <= w - 12 - 150, "clear of the action column")
		expect.eq(band.width, band.right - band.left, "width")
	end
	expect.truthy(HudLayout.topBand("phone", 801).width >= 300, "wide enough for a hint at 801")
end

tests["top band never has negative width on a tiny screen"] = function()
	expect.eq(HudLayout.topBand("phone", 300).width, 0, "phone")
	expect.truthy(HudLayout.topBand("desktop", 100).width >= 0, "desktop")
end

tests["top stack: carried pill, timer and toast stack down without overlapping"] = function()
	local none = HudLayout.topStack(8, false, false)
	expect.eq(none.carryY, 8, "carry")
	expect.eq(none.timerY, 8, "timer")
	expect.eq(none.toastY, 8, "toast")
	local both = HudLayout.topStack(8, true, true)
	expect.truthy(both.timerY > both.carryY, "timer under the pill")
	expect.truthy(both.toastY > both.timerY, "toast under the timer")
	local hinted = HudLayout.topStack(80, true, false)
	expect.eq(hinted.carryY, 80, "base moves everything under the hint banner")
	expect.truthy(hinted.toastY > hinted.carryY, "toast under the pill")
end

tests["egg card fits the band and the screen"] = function()
	local band = HudLayout.topBand("phone", 801)
	local card = HudLayout.eggCard(band, 355)
	expect.truthy(card.width <= band.width, "inside the band")
	expect.truthy(card.height >= 130 and card.height <= 150, "height range")
	expect.truthy(card.centerY - card.height / 2 > 70, "below the hint banner")
	expect.truthy(card.centerY + card.height / 2 < 355 - 40, "above the bottom edge")
	local wide = HudLayout.eggCard(HudLayout.topBand("desktop", 1440), 854)
	expect.eq(wide.width, 340, "capped")
end

tests["PC eggs panel stays on screen with a bottom margin"] = function()
	for _, h in { 600, 720, 854, 1080 } do
		local pop = HudLayout.oddsPopup("desktop", h)
		local bottom = (pop.centerScale + pop.heightScale / 2) * h
		local top = (pop.centerScale - pop.heightScale / 2) * h
		expect.truthy(bottom <= h - HudLayout.DESKTOP.inset + 0.001, `panel bottom clear of the bottom edge at {h}`)
		expect.truthy(top >= 0, `panel top on screen at {h}`)
	end
	local phone = HudLayout.oddsPopup("phone", 413)
	expect.eq(phone.heightScale, 0.86, "phone keeps 86%")
	expect.eq(phone.centerScale, 0.5, "phone centred")
end

tests["left group: the Settings gear sits on the pill's row, in reach, clear of the stack and the bottom"] = function()
	for _, case in { { "phone", 801, 355 }, { "phone", 640, 300 }, { "desktop", 1455, 818 } } do
		local g = HudLayout.leftGroup(case[1] :: any, case[2] :: number, case[3] :: number, 5)
		expect.truthy(g.gear.w >= HudLayout.TAP_MIN and g.gear.h >= HudLayout.TAP_MIN, "tap size")
		expect.truthy(g.gear.x >= g.pill.x + g.pill.w, "right of the pill, not over it")
		expect.truthy(g.gear.y >= g.top + g.stackH, "under the stack, not over a button")
		expect.truthy(g.gear.y >= 0, "inside the safe area, never in the top bar")
		expect.truthy(g.gear.x + g.gear.w <= (case[2] :: number) / 2, "left half of the screen")
		expect.truthy(
			g.gear.y + g.gear.h <= (case[3] :: number) - HudLayout.PHONE.stackBottomReserve + 8,
			"above the thumbstick zone"
		)
	end
end

tests["PC keys are unique and never take the movement, prompt or hotbar keys"] = function()
	local taken: { [string]: boolean } = {}
	local function claim(key: string, what: string)
		expect.falsy(taken[key], `{what}: key {key} is used twice`)
		expect.eq(#key, 1, `{what}: one character`)
		taken[key] = true
	end
	for _, slot in HudLayout.SLOTS do
		claim(slot.keyLabel, slot.action)
	end
	for _, reserved in { "W", "A", "S", "D", "E", "F", "T" } do
		taken[reserved] = true -- move, jar prompt, steal prompt, chat/emote
	end
	claim(HudLayout.KEYS.stack.RaidLog, "raidLog")
	claim(HudLayout.KEYS.collect, "collect")
	claim(HudLayout.KEYS.buyEgg, "buyEgg")
	claim(HudLayout.KEYS.event, "event")
	for id, key in HudLayout.KEYS.gear do
		claim(key, id)
	end
end

tests["the event pill sits right of the gear on its row, clear of the stack, the corners and the thumbstick"] = function()
	for _, case in { { "phone", 801, 413 }, { "phone", 667, 375 }, { "phone", 932, 430 }, { "desktop", 1440, 900 } } do
		local g = HudLayout.leftGroup(case[1] :: any, case[2] :: number, case[3] :: number, 5)
		local p = HudLayout.eventPill(g, case[2] :: number)
		expect.truthy(p.x >= g.gear.x + g.gear.w, "right of the gear")
		expect.eq(p.y, g.gear.y, "level with the gear")
		expect.truthy(p.h >= HudLayout.TAP_MIN, "tap size")
		expect.truthy(p.y >= g.top + g.stackH, "under the stack")
		expect.truthy(
			p.y + p.h <= (case[3] :: number) - HudLayout.PHONE.stackBottomReserve + 8,
			"above the thumbstick zone"
		)
		expect.truthy(p.y > 0, "not in the top left")
		expect.truthy(p.x + p.w <= (case[2] :: number) * 0.6, "well left of the right action column")
	end
end

tests["the event pill clears every left-group button and the action column; the free-egg card is detected"] = function()
	local W, H = 801, 413
	local g = HudLayout.leftGroup("phone", W, H, 5)
	local p = HudLayout.eventPill(g, W)
	for i, cell in g.cells do
		expect.falsy(
			HudLayout.overlaps(p, { x = g.left + cell.x, y = g.top + cell.y, w = cell.w, h = cell.h }),
			`stack cell {i}`
		)
	end
	expect.falsy(HudLayout.overlaps(p, g.pill), "Glow pill")
	expect.falsy(HudLayout.overlaps(p, g.gear), "gear")
	local col = HudLayout.actionColumn("phone", W, H, 2)
	expect.falsy(
		HudLayout.overlaps(p, { x = W - HudLayout.COLUMN_MARGIN - col.width, y = 0, w = col.width, h = H }),
		"action column"
	)
	-- The free-egg card is 340 x 176 centred on the screen: there is no room beside the gear, so the
	-- controller hides the pill while it overlaps (this is what it checks).
	local card = { x = W / 2 - 170, y = H / 2 - 88, w = 340, h = 176 }
	expect.truthy(HudLayout.overlaps(p, card), "the pill would cover the free-egg card")
	expect.falsy(HudLayout.overlaps({ x = 0, y = 0, w = 10, h = 10 }, card), "far rects do not overlap")
end

tests["every gamepad button is a real one and used once"] = function()
	local seen: { [string]: boolean } = {}
	local list =
		{ HudLayout.PAD.collect, HudLayout.PAD.buyEgg, HudLayout.PAD.raid, HudLayout.PAD.menu, HudLayout.PAD.back }
	for _, k in HudLayout.PAD.gear do
		table.insert(list, k)
	end
	for _, k in list do
		expect.falsy(seen[k], `{k} used twice`)
		seen[k] = true
	end
	expect.falsy(seen.ButtonX, "X stays the world prompt (jar, steal)")
	expect.falsy(seen.ButtonA, "A stays jump and press")
end

return tests
