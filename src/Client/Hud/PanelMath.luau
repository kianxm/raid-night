--!strict
--[[
	PanelMath (owner: ui agent): pure maths that keeps a centred panel clear of the Roblox touch
	controls (the jump button, the thumbstick). No Roblox APIs, so Lune tests it. The caller reads
	each control's real AbsolutePosition and AbsoluteSize; nothing here assumes a pixel position.
]]

local PanelMath = {}

export type Rect = { x: number, y: number, w: number, h: number }
export type Span = { left: number, right: number, center: number, width: number }

local function overlapsY(a: Rect, top: number, bottom: number): boolean
	return a.y < bottom and a.y + a.h > top
end

-- `base` is the panel's wanted horizontal span (left, right) and `top`/`bottom` its vertical span,
-- all in the same pixels as the blockers. A blocker that overlaps the panel vertically pushes the
-- near edge of the panel off it by `margin`: a blocker on the right half cuts the right edge, one
-- on the left half raises the left edge. The span never gets narrower than `minWidth` (the base
-- width when that is smaller already), and never grows past the base.
function PanelMath.fit(
	baseLeft: number,
	baseRight: number,
	top: number,
	bottom: number,
	blockers: { Rect },
	margin: number,
	minWidth: number
): Span
	local left, right = baseLeft, baseRight
	local mid = (baseLeft + baseRight) / 2
	for _, b in blockers do
		if b.w > 0 and b.h > 0 and overlapsY(b, top, bottom) and b.x < right and b.x + b.w > left then
			if b.x + b.w / 2 >= mid then
				right = math.min(right, b.x - margin)
			else
				left = math.max(left, b.x + b.w + margin)
			end
		end
	end
	local floor = math.min(minWidth, baseRight - baseLeft)
	if right - left < floor then
		-- Not enough room: keep the floor width on the side the blockers allow, never over them.
		right = math.max(right, left + floor)
	end
	return { left = left, right = right, center = (left + right) / 2, width = right - left }
end

return PanelMath
