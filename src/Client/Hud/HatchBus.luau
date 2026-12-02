--!strict
--[[
	HatchBus (owner: ui agent): lets a screen that bought an egg (the Shop) ask the HUD to play the
	hatch popup for the critter the server returned. Display only; carries what the server answered.
]]

local HatchBus = {}

local listeners: { (any) -> () } = {}

function HatchBus.connect(fn: (any) -> ())
	table.insert(listeners, fn)
end

function HatchBus.fire(critter: any)
	for _, fn in listeners do
		fn(critter)
	end
end

return HatchBus
