--!strict
local expect = require("../lib/expect")
local Profile = require("../../src/Shared/Profile")
local OnboardingMath = require("../../src/Client/Hud/OnboardingMath")

local tests = {}

tests["every server onboarding step has exactly one hint"] = function()
	for _, step in Profile.ONBOARDING_STEPS do
		local hint = OnboardingMath.hintFor({ step = 0, nextStepId = step.id, complete = false })
		expect.truthy(hint, `hint for {step.id}`)
		expect.eq((hint :: any).stepId, step.id, "same id")
	end
end

tests["only the client step has a Got it button"] = function()
	local function h(id: string): any
		return OnboardingMath.hintFor({ step = 1, nextStepId = id, complete = false })
	end
	expect.eq(h("raidLogTip").ack, true, "tip acks")
	expect.eq(h("hatch").ack, false, "hatch is server-decided")
	expect.eq(h("stealHome").ack, false, "steal")
end

tests["touch: Collect and Buy Egg name the on-screen buttons, no marker until the steal"] = function()
	local touch = { desktop = false, stored = 50, inReach = true }
	local function h(id: string): any
		return OnboardingMath.hintFor({ step = 1, nextStepId = id, complete = false }, touch)
	end
	expect.eq(h("collect").stringKey, "obCollect", "Tap Collect")
	expect.eq(h("collect").target, "none", "the button needs no marker")
	expect.eq(h("buyEgg").stringKey, "obBuyEgg", "Tap Buy Egg")
	expect.eq(h("stealHome").stringKey, "obStealTouch", "touch grab words")
	expect.eq(h("stealHome").target, "tutorialDen", "arrow at the tutorial den")
end

tests["PC: Collect points at the Glow Jar, the egg is bought from Eggs, the grab uses F"] = function()
	local pc = { desktop = true, stored = 50, inReach = true }
	local function h(id: string): any
		return OnboardingMath.hintFor({ step = 1, nextStepId = id, complete = false }, pc)
	end
	expect.eq(h("collect").stringKey, "obCollectPc", "Collect words")
	expect.eq(h("collect").target, "jar", "marker over the jar")
	expect.eq(h("collect").arrow, true, "arrow flag follows the target")
	expect.eq(h("buyEgg").stringKey, "obBuyEggPc", "Eggs then Buy")
	expect.eq(h("stealHome").stringKey, "obSteal", "hold F")
end

tests["after the grab the steal step says carry it home and points home, on every input"] = function()
	for _, desktop in { true, false } do
		local hint: any = OnboardingMath.hintFor(
			{ step = 4, nextStepId = "stealHome", complete = false },
			{ desktop = desktop, carrying = true }
		)
		expect.eq(hint.stringKey, "obCarryHome", "carry home words")
		expect.eq(hint.target, "home", "marker over the den")
	end
end

tests["no free-egg hint once the player owns a critter"] = function()
	local status = { step = 0, nextStepId = "hatch", complete = false }
	expect.truthy(OnboardingMath.hintFor(status, { critters = 0 }), "empty den: hatch")
	expect.truthy(OnboardingMath.hintFor(status, {}), "unknown count: hatch")
	expect.eq(OnboardingMath.hintFor(status, { critters = 2 }), nil, "has critters: nothing")
end

tests["the free egg and place hints have no marker"] = function()
	local function h(id: string): any
		return OnboardingMath.hintFor({ step = 0, nextStepId = id, complete = false }, { desktop = true })
	end
	expect.eq(h("hatch").target, "none", "hatch")
	expect.eq(h("place").target, "none", "place")
	expect.eq(h("raidLogTip").target, "none", "tip")
end

tests["no hint for finished, old-save, unknown or malformed status"] = function()
	expect.eq(OnboardingMath.hintFor({ step = 6, complete = true }), nil, "complete")
	expect.eq(OnboardingMath.hintFor({ step = 3, nextStepId = "buyEgg", complete = true }), nil, "complete wins")
	expect.eq(OnboardingMath.hintFor({ step = 2, nextStepId = "newThing", complete = false }), nil, "unknown id")
	expect.eq(OnboardingMath.hintFor({ step = 2, complete = false }), nil, "no next id")
	expect.eq(OnboardingMath.hintFor(nil), nil, "nil")
	expect.eq(OnboardingMath.hintFor("x"), nil, "string")
end

tests["arrow points ahead, left, right and behind relative to the camera"] = function()
	-- Camera looks down +Z: +X is on the left.
	expect.near(OnboardingMath.arrowDegrees(0, 1, 0, 10), 0, 0.001, "ahead")
	expect.near(OnboardingMath.arrowDegrees(0, 1, 10, 0), -90, 0.001, "left")
	expect.near(OnboardingMath.arrowDegrees(0, 1, -10, 0), 90, 0.001, "right")
	expect.near(math.abs(OnboardingMath.arrowDegrees(0, 1, 0, -10)), 180, 0.001, "behind")
	-- Camera looks down -Z (Roblox default): +X is on the right.
	expect.near(OnboardingMath.arrowDegrees(0, -1, 10, 0), 90, 0.001, "+X is right when looking -Z")
end

tests["arrow handles zero offset and zero look"] = function()
	expect.eq(OnboardingMath.arrowDegrees(0, 1, 0, 0), 0, "on top of it")
	expect.eq(OnboardingMath.arrowDegrees(0, 0, 5, 5), 0, "looking straight down")
end

tests["distance rounds to 5 studs"] = function()
	expect.eq(OnboardingMath.roundedDistance(3, 4), 5, "5")
	expect.eq(OnboardingMath.roundedDistance(0, 12), 10, "12 -> 10")
	expect.eq(OnboardingMath.roundedDistance(0, 13), 15, "13 -> 15")
	expect.eq(OnboardingMath.roundedDistance(0, 1), 0, "near")
end

-- An 800x400 gui; the safe area is the part no HUD covers.
local VIEW_W = 800
local safe = { left = 190, top = 90, right = 610, bottom = 320 }

tests["marker sits on the target when it is ahead and inside the safe area"] = function()
	local p = OnboardingMath.markerPlacement(400, 150, true, VIEW_W, safe)
	expect.eq(p.side, "none", "ahead: on target")
	expect.eq(p.x, 400, "x")
	expect.eq(p.y, 150, "y")
end

tests["marker hugs the edge the target went past: left and right"] = function()
	local left = OnboardingMath.markerPlacement(-50, 150, true, VIEW_W, safe)
	expect.eq(left.side, "left", "left")
	expect.eq(left.x, 190, "left edge")
	expect.eq(left.y, 150, "keeps the target's height")
	local right = OnboardingMath.markerPlacement(900, 400, true, VIEW_W, safe)
	expect.eq(right.side, "right", "right")
	expect.eq(right.x, 610, "right edge")
	expect.eq(right.y, 320, "clamped to the safe height")
end

tests["a target straight ahead but above or below the safe area is up or down, never left or right"] = function()
	local up = OnboardingMath.markerPlacement(395, 20, true, VIEW_W, safe)
	expect.eq(up.side, "up", "above")
	expect.eq(up.x, 395, "stays lined up with the target")
	local down = OnboardingMath.markerPlacement(405, 380, true, VIEW_W, safe)
	expect.eq(down.side, "down", "below")
end

tests["behind the camera the point is flipped: near the middle is turn around, else the side to turn"] = function()
	-- Mirrored projection: a target behind-right lands on the LEFT of the screen.
	local behindRight = OnboardingMath.markerPlacement(100, 200, false, VIEW_W, safe)
	expect.eq(behindRight.side, "right", "behind and to the right: turn right")
	local behindLeft = OnboardingMath.markerPlacement(700, 200, false, VIEW_W, safe)
	expect.eq(behindLeft.side, "left", "behind and to the left: turn left")
	local straightBehind = OnboardingMath.markerPlacement(410, 200, false, VIEW_W, safe)
	expect.eq(straightBehind.side, "down", "straight behind: turn around")
	expect.eq(straightBehind.y, 320, "pinned to the bottom of the safe area")
end

tests["distance words are plain: Close, a number, or Far"] = function()
	local key, n = OnboardingMath.distanceWord(0, 5)
	expect.eq(key, "obClose", "near")
	expect.eq(n, 5, "number")
	local mid, m = OnboardingMath.distanceWord(0, 60)
	expect.eq(mid, nil, "number only")
	expect.eq(m, 60, "60")
	expect.eq((OnboardingMath.distanceWord(0, 400)), "obFar", "far")
end

tests["steal hint: walk to the den until the prompt is in reach, then hold"] = function()
	local status = { step = 4, nextStepId = "stealHome", complete = false }
	for _, desktop in { true, false } do
		local far: any = OnboardingMath.hintFor(status, { desktop = desktop, inReach = false })
		expect.eq(far.stringKey, "obWalkToDen", "walk first")
		expect.eq(far.target, "tutorialDen", "marker on the den")
		local unknown: any = OnboardingMath.hintFor(status, { desktop = desktop })
		expect.eq(unknown.stringKey, "obWalkToDen", "no reach info means walk")
		local near: any = OnboardingMath.hintFor(status, { desktop = desktop, inReach = true })
		expect.eq(near.stringKey, if desktop then "obSteal" else "obStealTouch", "hold once in reach")
	end
end

tests["buy-egg hint always says what to do: wait, collect again, or buy"] = function()
	local status = { step = 3, nextStepId = "buyEgg", complete = false }
	local wait: any = OnboardingMath.hintFor(status, { desktop = false, glowMissing = 37.2 })
	expect.eq(wait.stringKey, "obWait", "wait then collect")
	expect.eq(wait.missing, 38, "rounded up")
	local partly: any = OnboardingMath.hintFor(status, { desktop = false, glowMissing = 37.2, stored = 10 })
	expect.eq(partly.stringKey, "obWait", "jar not enough yet")
	expect.eq(partly.missing, 38, "same number as the Buy Egg chip, jar or not")
	local again: any = OnboardingMath.hintFor(status, { desktop = false, glowMissing = 36, stored = 36 })
	expect.eq(again.stringKey, "obCollectAgain", "jar has enough: collect again")
	local again_pc: any = OnboardingMath.hintFor(status, { desktop = true, glowMissing = 20, stored = 30 })
	expect.eq(again_pc.stringKey, "obCollectPc", "PC: press E at the jar")
	expect.eq(again_pc.target, "jar", "PC marker on the jar")
	local ok: any = OnboardingMath.hintFor(status, { desktop = false, glowMissing = 0 })
	expect.eq(ok.stringKey, "obBuyEgg", "can afford")
	local pc: any = OnboardingMath.hintFor(status, { desktop = true, glowMissing = 0 })
	expect.eq(pc.stringKey, "obBuyEggPc", "PC can afford")
end

tests["highlight wraps each key word once in gold"] = function()
	local out = OnboardingMath.highlight("Tap Collect to bank your Glow", "FFD84D")
	expect.eq(out, 'Tap <font color="#FFD84D">Collect</font> to bank your Glow', "one word")
	local two =
		OnboardingMath.highlight("Raids on your den show up in the Raid Log. Tap Revenge to get even.", "FFD84D")
	expect.truthy(string.find(two, ">Raid Log</font>", 1, true) ~= nil, "Raid Log")
	expect.truthy(string.find(two, ">Revenge</font>", 1, true) ~= nil, "Revenge")
	expect.eq(OnboardingMath.highlight("Walk to the glowing den", "FFD84D"), "Walk to the glowing den", "none")
end

tests["collect waits for the jar to fill"] = function()
	local status = { complete = false, nextStepId = "collect", step = 2 }
	for _, desktop in { true, false } do
		local early = OnboardingMath.hintFor(status, { desktop = desktop, stored = 3 })
		expect.eq((early :: any).stringKey, "obCollectFilling", "filling while below the minimum")
		expect.eq((early :: any).target, "none", "no jar marker yet")
		local unknown = OnboardingMath.hintFor(status, { desktop = desktop })
		expect.eq((unknown :: any).stringKey, "obCollectFilling", "unknown stored counts as filling")
		local ready = OnboardingMath.hintFor(status, { desktop = desktop, stored = OnboardingMath.COLLECT_MIN_STORED })
		expect.eq((ready :: any).stringKey, if desktop then "obCollectPc" else "obCollect", "collect once full enough")
	end
end

tests["lockdown shows only once onboarding is complete"] = function()
	expect.eq(OnboardingMath.lockdownVisible(nil), false, "unknown")
	expect.eq(OnboardingMath.lockdownVisible({ complete = false, nextStepId = "stealHome" }), false, "mid-way")
	expect.eq(OnboardingMath.lockdownVisible({ complete = true }), true, "done")
end

tests["steal hint: standing in your own den says leave it, never walk to the glowing den"] = function()
	local status = { step = 4, nextStepId = "stealHome", complete = false }
	local home: any = OnboardingMath.hintFor(status, { inReach = false, inOwnDen = true })
	expect.eq(home.stringKey, "obLeaveDen", "leave the den")
	expect.eq(home.target, "tutorialDen", "still points at the den to raid")
	local reach: any = OnboardingMath.hintFor(status, { inReach = true, inOwnDen = true })
	expect.eq(reach.stringKey, "obStealTouch", "in reach beats leave")
end

tests["goal hint after onboarding: Collect, Buy Egg, else raid; never during onboarding or a raid"] = function()
	local done = { complete = true }
	local function g(ctx: any): any
		return OnboardingMath.goalFor(done, ctx)
	end
	expect.eq(OnboardingMath.goalFor({ complete = false, nextStepId = "hatch" }, {}), nil, "onboarding owns its hints")
	expect.eq(OnboardingMath.goalFor(nil, {}), nil, "unknown status")
	expect.eq(g({ inRaid = true, stored = 500 }), nil, "no hint in a raid")
	expect.eq(g({ stored = 358, glowMissing = 100 }).stringKey, "obCollectAgain", "waiting Glow covers the egg")
	expect.eq(g({ stored = 5, glowMissing = 0, canAfford = true }).stringKey, "obBuyEgg", "affordable egg")
	expect.eq(g({ stored = 40, glowMissing = 500 }).stringKey, "obCollect", "some Glow waiting")
	expect.eq(g({ stored = 2, glowMissing = 500 }).stringKey, "goalRaid", "otherwise try a raid")
	expect.eq(g({ desktop = true, stored = 2, glowMissing = 500 }).stringKey, "goalRaidPC", "PC says Click Raid")
	expect.eq(g({ desktop = true, stored = 358, glowMissing = 100 }).target, "jar", "PC points at the jar")
end

return tests
