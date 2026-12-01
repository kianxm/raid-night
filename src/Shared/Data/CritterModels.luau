--!strict
--[[
	CritterModels: species id -> imported Roblox asset ids.

	This table is the source of truth for critter asset ids. Add an entry only for an asset
	marked "approved" in assets/LEDGER.md. No other code change: a species with an entry is
	drawn from its model, every other species keeps the procedural placeholder
	(Shared/CritterVisuals.source, Server/Economy/CritterView).

	Fields (all optional, Roblox asset ids):
	  model      a packaged Model asset (InsertService:LoadAsset). Wins over `mesh` when both exist.
	  mesh       a mesh asset; the server builds a MeshPart from it (AssetService:CreateMeshPartAsync)
	  texture    the mesh's texture (MeshPart.TextureID)
	  icon       2D icon for UI (shop, inventory, raid log)
	  animation  the happy den idle, played looped on the model's Animator

	Empty for now, so every critter draws as its placeholder.
	Keys are species ids from Data/Critters.luau and are permanent like them.
]]

export type ModelIds = {
	model: number?,
	mesh: number?,
	texture: number?,
	icon: number?,
	animation: number?,
}

local models: { [string]: ModelIds } = {
	-- dusk_mouse = { mesh = 0, texture = 0, icon = 0, animation = 0 },
}

for _, ids in models do
	table.freeze(ids)
end

return table.freeze(models)
