# 83 Scripter: F20 round 1 (server/shared)

## Changed
- `src/Server/Economy/CritterView.luau`: CreateMeshPartAsync with Box collision + Automatic render fidelity; prefetch uses a queue of 4 workers; a failed load retries twice (3 s, 6 s) before the one `warn`; `onReady({speciesId})` is now called once per 0.5 s batch (IncomeService ignores the argument, so one den redraw per batch); each loaded template is copied to `ReplicatedStorage.CritterTemplates.<id>`; duplicate module comment fixed.
- `src/Shared/Config.luau`: `CritterMesh.fitFactor` 1 -> 1.6.
- `src/Shared/Data/CritterModels.luau`: header lists `yaw`.
- `tests/specs/CritterVisuals.spec.luau`: fitFactor > 0 spec, `-math.huge` yaw case.
- `docs/contracts.md` ("Generated critter meshes (F20)"): value + reason, fidelity, untextured fallback line, prefetch behaviour, client hook.

## Size measurement
Pads: 5 studs wide, centres 6 apart across a row, 7 between rows (`Plots.Layout`). At 1.6 the widest Common is 2.88 studs, the widest Uncommon 3.84 (both inside the pad), so neighbours leave about 2+ studs clear. 1.6 is the cap, and it fits. Carried and tutorial critters use the same builder (same size). In Play, seeded pads 1-6 showed meshes of 1.6-3.3 studs wide at 6 stud spacing, no overlap.

## Client hook for the ui-builder
`ReplicatedStorage:WaitForChild("CritterTemplates", timeout)` then `:FindFirstChild(speciesId)` (a Model; also listen to `ChildAdded` for later arrivals). Clone it into a ViewportFrame WorldModel/camera (bottom-centre pivot, faces -Z with yaw applied, no effects, no scripts). No child for a species = no model: keep the old art. Do not parent the original.

## Verify
Four checks clean (773 pass, stylua, selene 0, luau-analyze 0). Studio script lengths match (CritterView 22189, Config 14311, CritterModels 4112). Play: 19 templates present, all Box/Automatic, Output has only the existing rbxassetid://203785492 messages. Place saved.

## Open questions
- `design/ARCH.md` not edited (design/ is off limits for the scripter); the producer should add one line for `ReplicatedStorage.CritterTemplates`.
- Not committed. No screenshot taken; the sizes were checked numerically.
- Name-label overlap (problem 3) is a client/ui matter; labels sit at the model top, which is now higher.
