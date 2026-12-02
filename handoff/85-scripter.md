# 85 Scripter: F20 round 2 (server/shared)

## Changed
- `src/Shared/Config.luau`: `CritterMesh.fitFactor` 1.6 -> 2.05; new keys `fillLightColor` ("#BFE3FF"), `fillLightBrightness` 1.5, `fillLightRange` 14, `fillLightHeight` 1.5.
- `src/Server/Economy/CritterView.luau`: `addFillLight` adds one PointLight "FillLight" on an Attachment above each mesh critter (MeshPart root only; placeholders unchanged). Requires Config.
- `tests/specs/CritterVisuals.spec.luau`: fitFactor <= 2.2 and gap >= 1, fill light key checks.
- `docs/contracts.md` ("Generated critter meshes (F20)"): new value, measurement, fill light keys.
- `evidence/F20-r2-den.jpg`: 801x413, 6 critters, ~13 studs, night.

## Measurement
Model extents in `ReplicatedStorage.CritterTemplates` at 1.6 divided by 1.6: widest X is wick_cat (Uncommon) 2.4 at factor 1; next moonquill 2.21. Pads are 6 apart across a row, 7 between rows. Gap = 6 - 2.4f >= 1 gives f <= 2.08; 2.05 gives 1.08 studs (rows: Z max 2.4f = 4.92 of 7, fine). Live den at 2.05 (6 critters): widest X 4.28; all inside the 5-stud pad.

## Light route
Not a per-pad SpotLight: one new light per critter, but the tier PointLight already sits inside the mesh (surface faces away, hence dark). The fill light costs N dynamic lights per placed critter, zero map lights, so the F18 12/16 map count is unchanged. Brightness 2.5 washed textures to white at close range; 1.5 keeps them readable.

## Verify
Four checks clean (773 pass, stylua, selene 0, luau-analyze 0). Studio lengths match (Config 14921, CritterView 23139). Play: no game errors (only the old rbxassetid://203785492 messages). Place saved.

## Open questions
- Rare and above have no meshes yet and a larger `placeholderSize` (3 and up): 2.05 would exceed the pitch for them. Re-measure (or add a per-tier factor) when they get meshes.
- The fill light is a dynamic light per critter; a full 30-pad den is 30 lights near each other. Roblox light limits per surface may bite; check on a phone in the final pass.
- Not committed. Moonlit critters now have two lights (FillLight and MoonlitLight).
