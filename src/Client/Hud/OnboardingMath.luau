--!strict
--[[
	OnboardingMath (owner: ui agent): pure helpers for the first-5-minutes hints (Appendix C).
	Maps the server's onboarding step to one hint and aims the guidance arrow. No Roblox
	services, so Lune can test it. The server decides progress; this only picks what to show.
]]

local OnboardingMath = {}

-- What the guidance marker points at.
export type Target = "none" | "tutorialDen" | "home" | "jar"

export type Hint = {
	stepId: string,
	stringKey: string, -- key into Strings
	target: Target, -- world thing the marker floats over ("none" = no marker)
	arrow: boolean, -- target ~= "none"
	ack: boolean, -- show a "Got it" button that sends AckOnboarding (client-only step)
	missing: number?, -- Glow still needed (stringKey "shopNeedGlow" takes it as {n})
}

-- Where the player is and what they hold; the words and the target depend on both.
export type Context = {
	desktop: boolean?, -- keyboard and mouse (HudLayout "desktop"), else touch
	carrying: boolean?, -- carrying the tutorial critter
	stored: number?, -- Glow waiting in the jar (predicted); nil = not known yet
	inReach: boolean?, -- a StealPrompt is in reach (the Steal button is showing)
	glowMissing: number?, -- Glow short of the egg price (0 or nil = can afford); touch wait hint
	inOwnDen: boolean?, -- standing inside the player's own den (the steal step says to leave it)
	critters: number?, -- critters the player owns (nil = not known yet); the free-egg hint is for an empty den
	canAfford: boolean?, -- banked Glow covers the next egg (goal hint)
	inRaid: boolean?, -- a raid HUD is up: no goal hint
}

-- The Collect step waits until the jar holds this much, so the first collect never reads "+0".
OnboardingMath.COLLECT_MIN_STORED = 10

local function hint(stepId: string, stringKey: string, target: Target, ack: boolean?): Hint
	return { stepId = stepId, stringKey = stringKey, target = target, arrow = target ~= "none", ack = ack == true }
end

-- One hint per step id (Profile.ONBOARDING_STEPS). Unknown ids show nothing, so a step added
-- later on the server never breaks an older client.
local STEP_IDS: { [string]: boolean } = {
	hatch = true,
	place = true,
	collect = true,
	buyEgg = true,
	stealHome = true,
	raidLogTip = true,
}

-- The hint for an OnboardingStatus, or nil when none should show (old player, finished, bad data).
-- Words follow the input: touch taps the Collect and Buy Egg buttons on screen; with a keyboard
-- Collect is the Glow Jar prompt (press E) and the egg is bought from the Eggs slot, whose panel
-- shows the odds first. After the grab the steal step points home instead of the tutorial den.
function OnboardingMath.hintFor(status: any, ctx: Context?): Hint?
	if type(status) ~= "table" or status.complete ~= false then
		return nil
	end
	local id = status.nextStepId
	if type(id) ~= "string" or not STEP_IDS[id] then
		return nil
	end
	local desktop = ctx ~= nil and ctx.desktop == true
	local carrying = ctx ~= nil and ctx.carrying == true
	if id == "hatch" then
		-- The free egg is for a player with no critter. Someone who already owns one (a seeded save,
		-- a revenge raid before the first hatch) gets no "Hatch your free egg" banner.
		if ctx ~= nil and ctx.critters ~= nil and ctx.critters > 0 then
			return nil
		end
		return hint(id, "obHatch", "none")
	elseif id == "place" then
		return hint(id, "obPlace", "none")
	elseif id == "collect" then
		local stored = if ctx ~= nil then ctx.stored else nil
		if stored == nil or stored < OnboardingMath.COLLECT_MIN_STORED then
			return hint(id, "obCollectFilling", "none")
		end
		if desktop then
			return hint(id, "obCollectPc", "jar")
		end
		return hint(id, "obCollect", "none")
	elseif id == "buyEgg" then
		-- Short of the egg price: always say what to DO. Glow already waiting in the jar enough to
		-- afford it means "Collect again" (never a stale "Need N more"); otherwise wait for the jar.
		local missing = if ctx ~= nil then ctx.glowMissing else nil
		if missing ~= nil and missing > 0 then
			local stored = if ctx ~= nil then ctx.stored else nil
			if stored ~= nil and stored >= missing then
				if desktop then
					return hint(id, "obCollectPc", "jar")
				end
				return hint(id, "obCollectAgain", "none")
			end
			-- Same number as the Buy Egg chip ("Need N more"): the server price less banked Glow.
			local h = hint(id, "obWait", "none")
			h.missing = math.ceil(missing)
			return h
		end
		return hint(id, if desktop then "obBuyEggPc" else "obBuyEgg", "none")
	elseif id == "stealHome" then
		if carrying then
			return hint(id, "obCarryHome", "home")
		end
		-- Already home: the den to raid is somewhere else, so say "leave", not "walk to the den".
		if ctx ~= nil and ctx.inOwnDen == true and ctx.inReach ~= true then
			return hint(id, "obLeaveDen", "tutorialDen")
		end
		-- Walk first; "hold" only once the prompt (and the Steal button) is actually showing.
		if ctx == nil or ctx.inReach ~= true then
			return hint(id, "obWalkToDen", "tutorialDen")
		end
		return hint(id, if desktop then "obSteal" else "obStealTouch", "tutorialDen")
	end
	return hint(id, "obRaidLog", "none", true)
end

-- The one next-goal hint after onboarding is finished (fixlist 28, 41): Collect when the jar holds enough
-- to matter (or enough to cover the next egg), Buy Egg when the egg is affordable, else "Try a raid".
-- nil while onboarding is still running (hintFor owns that), before the status is known, or in a raid.
function OnboardingMath.goalFor(status: any, ctx: Context?): Hint?
	if type(status) ~= "table" or status.complete ~= true or ctx == nil or ctx.inRaid == true then
		return nil
	end
	local stored = ctx.stored or 0
	local missing = ctx.glowMissing or 0
	local desktop = ctx.desktop == true
	if missing > 0 and stored >= missing then
		return hint("goal", if desktop then "obCollectPc" else "obCollectAgain", if desktop then "jar" else "none")
	end
	if missing == 0 and ctx.canAfford == true then
		return hint("goal", if desktop then "obBuyEggPc" else "obBuyEgg", "none")
	end
	if stored >= OnboardingMath.COLLECT_MIN_STORED then
		return hint("goal", if desktop then "obCollectPc" else "obCollect", if desktop then "jar" else "none")
	end
	return hint("goal", if desktop then "goalRaidPC" else "goalRaid", "none")
end

-- Gold key words for the hint banner (RichText). Each word is wrapped once, case-sensitive, longest
-- first so "Raid Log" wins over "Raid". Pure.
OnboardingMath.KEY_WORDS =
	{ "Raid Log", "Buy Egg", "Critters", "Collect", "Revenge", "Steal", "Grab", "Got it", "Hatch" }

function OnboardingMath.highlight(message: string, gold: string): string
	local out = message
	local used: { [string]: boolean } = {}
	for _, word in OnboardingMath.KEY_WORDS do
		local at = string.find(out, word, 1, true)
		if at and not used[word] then
			-- Skip a word already inside a tag we added.
			local before = string.sub(out, 1, at - 1)
			local opens = select(2, string.gsub(before, "<font", ""))
			local closes = select(2, string.gsub(before, "</font>", ""))
			if opens == closes then
				used[word] = true
				out = before .. `<font color="#{gold}">{word}</font>` .. string.sub(out, at + #word)
			end
		end
	end
	return out
end

-- The Lockdown button is for defending a den, so it stays hidden until onboarding is complete.
function OnboardingMath.lockdownVisible(status: any): boolean
	return type(status) == "table" and status.complete == true
end

-- Clockwise screen rotation in degrees for an arrow that points at a target. `look` is the
-- camera's horizontal look direction, `dx`/`dz` the offset to the target. 0 = straight ahead,
-- 90 = to the right, 180 = behind. An offset of zero points ahead.
function OnboardingMath.arrowDegrees(lookX: number, lookZ: number, dx: number, dz: number): number
	local len = math.sqrt(lookX * lookX + lookZ * lookZ)
	if len < 1e-6 or (dx == 0 and dz == 0) then
		return 0
	end
	local fx, fz = lookX / len, lookZ / len
	local ahead = dx * fx + dz * fz
	local right = dx * -fz + dz * fx -- the camera's right is look x up = (-fz, fx)
	return math.deg(math.atan2(right, ahead))
end

-- Distance in studs rounded to the nearest 5, for "12 studs" style text (never below 0).
function OnboardingMath.roundedDistance(dx: number, dz: number): number
	local d = math.sqrt(dx * dx + dz * dz)
	return math.floor(d / 5 + 0.5) * 5
end

-- Plain distance words for the marker: "Close" when near, "Far" when a long way, else the number
-- (rounded to 5) with no unit. Returns the Strings key or nil, and the number to show.
function OnboardingMath.distanceWord(dx: number, dz: number): (string?, number)
	local n = OnboardingMath.roundedDistance(dx, dz)
	if n <= 15 then
		return "obClose", n
	elseif n >= 150 then
		return "obFar", n
	end
	return nil, n
end

export type Rect = { left: number, top: number, right: number, bottom: number }
export type Side = "none" | "left" | "right" | "up" | "down"
export type Placement = { x: number, y: number, side: Side }

-- Where the guidance marker goes on screen, from the target's SCREEN position only (never world
-- or character facing). (sx, sy) is Camera:WorldToViewportPoint's point in the gui's own pixels,
-- `inFront` its flag, viewW the gui width. `safe` is the part of the screen no HUD covers.
-- In front and inside it: the marker sits on the target ("none"). In front but outside: it hugs the
-- edge the target went past ("left"/"right" first, else "up"/"down"). Behind the camera the
-- projection is mirrored, so the point is flipped through the screen centre: that points the way to
-- TURN. A target behind and near the middle is "down" (turn around), else left or right. Pure.
function OnboardingMath.markerPlacement(sx: number, sy: number, inFront: boolean, viewW: number, safe: Rect): Placement
	if inFront then
		if sx >= safe.left and sx <= safe.right and sy >= safe.top and sy <= safe.bottom then
			return { x = sx, y = sy, side = "none" }
		end
		if sx < safe.left then
			return { x = safe.left, y = math.clamp(sy, safe.top, safe.bottom), side = "left" }
		elseif sx > safe.right then
			return { x = safe.right, y = math.clamp(sy, safe.top, safe.bottom), side = "right" }
		elseif sy < safe.top then
			return { x = sx, y = safe.top, side = "up" }
		end
		return { x = sx, y = safe.bottom, side = "down" }
	end
	local fx = viewW - sx
	local midX = viewW / 2
	local midY = (safe.top + safe.bottom) / 2
	if math.abs(fx - midX) <= viewW * 0.12 then
		return { x = math.clamp(fx, safe.left, safe.right), y = safe.bottom, side = "down" }
	end
	local right = fx > midX
	return { x = if right then safe.right else safe.left, y = midY, side = if right then "right" else "left" }
end

return OnboardingMath
