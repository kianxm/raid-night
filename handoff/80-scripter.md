# 80 Scripter: F20 wiring for generated meshes (pilot dusk_mouse)

## Changed
- `src/Shared/Data/CritterModels.luau`: dusk_mouse = mesh 118597711025506, texture 71555397010654; new optional `yaw` (degrees) field, type and header updated.
- `src/Shared/CritterVisuals.luau`: pure `fitMeshScale(x,y,z,tier)` (largest dimension -> tier placeholderSize * Config.CritterMesh.fitFactor) and `yawRadians(ids)`.
- `src/Shared/Config.luau`: new `CritterMesh.fitFactor = 1`. `docs/contracts.md`: new "Generated critter meshes (F20)" section.
- `src/Server/Economy/CritterView.luau`: mesh sources use fitMeshScale (models keep the height fit), bottom-centre pivot, optional yaw turns the parts about the pivot (pivot heading unchanged).
- `tests/specs/CritterVisuals.spec.luau`: specs for both helpers; defined the missing `ID_FIELDS` and allowed `yaw` in the ids check.

## Mutations and glow on meshes
No new route needed: the existing effects already work on a textured MeshPart. Tier glow = PointLight + particles in the PrimaryPart. Shiny = sparkles. Moonlit = ForceField shell + light. Haunted = Transparency. Golden = clears TextureID, then Foil and gold Color (so the Color-ignored-with-texture problem is handled). Placeholders untouched.

## Load failure
`loadTemplate` already runs in pcall; failure keeps the placeholder with one `warn` (not an error).

## Verify
Four checks clean (772 pass, stylua, selene 0, luau-analyze 0). Rojo was connected: the 4 changed scripts match Studio by byte length. In Play: after prefetch, sourceFor(dusk_mouse) = mesh; built None/Shiny/Moonlit/Haunted/Golden all MeshPart, bounding size 1.80 x 1.71 x 1.35, bottom on pivot; Shiny has ShinySparkles, Moonlit rim shell + light, Haunted transparency 0.45, Golden Foil with no texture. Output had no errors (only the existing rbxassetid://203785492 messages).

## Open questions
- Not visually screenshotted; the world-builder should look at Common-tier glow at phone size.
- Moonlit shell grows the bounding box 12% (existing behaviour).
- Mesh/texture ids are tied to the generating account; verify in a published game for other users.
- Whether the pilot mouse faces -Z in the den as placed (yaw is 0); adjust `yaw` if not.
- Prefetch in play ran only after my manual call; IncomeService calls it at line 969, so confirm in a normal session.
