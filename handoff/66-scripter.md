# Handoff 66 - scripter, F18 step 2 (shop_stall landmark, lamp light, budget)

## What changed
- `src/Shared/WorldKit.luau`: new piece `shop_stall` (Anchor, 1 greybox part, artParts 5, no keepAnchor). denCost counts it (parts +1, instances +3 for prompt/gui/label, guis +1). Den `otherInstances` 10 -> 13.
- `src/Shared/Plots.luau` (Layout): `stallX -13, stallZ 36, stallSize 8, stallDepth 4, stallHeight 6` (den-local). Layout is not Config/Types/Net, so no contracts.md change.
- `src/Server/Services/DenWorldService.luau`: buildDen makes `ShopStall` (a part, child of the Den model, so it streams with the den) with a SHOP SurfaceGui, attribute `ShopStall=true`, and a `ProximityPrompt` named `ShopPrompt` (ActionText/ObjectText "Shop", hold 0, distance 14, no line of sight needed). Then `Kit.dress(stall, "shop_stall")`.
- `tests/specs/WorldKit.spec.luau`: manifest + budget numbers updated; two new tests (stall piece/placement/clearances for all 8 dens; worst-case map incl. lights and with-art ceilings).
- `evidence/F18-stall-greybox.jpg`: spawn view at 801x413, stall with "SHOP" in frame right of centre, beyond the pads.

## Deviation from D1 wording (please log)
One stall PER DEN on its own street frontage, not one in the plaza. A single plaza stall is not in the spawn view for dens 1, 4, 5, 8 (x = +-102 vs the plaza at 0) and the spawn faces the street directly. Each stall sits at den-local (-13, 36): 8 studs past the den's front border, beside the tutorial den (gap 4), clear of lamps, props and the plaza (tested). Stall front faces back at the den/spawn.

## Client hook (for the ui-builder)
Find a `BasePart` named `ShopStall` (attribute `ShopStall == true`) under `workspace.World.Dens.Den<n>`, child `ShopPrompt` (ProximityPrompt). Connect `ShopPrompt.Triggered` (fires on the local client for the triggering player) and open the existing Shop panel. Dens stream (Atomic), so use `workspace.DescendantAdded` / CollectionService-style wiring plus a scan; match `Name == "ShopPrompt"` and parent has `ShopStall`. No remote, no server logic. Only the local player's own den stall matters but all 8 are identical and harmless. Art later replaces the look only; the part stays (Transparency 1) and keeps the prompt.

## Lamp light (D3)
Already held by `lamp()` in DenWorldService: if the Kit art has no `Light` descendant the server adds one PointLight to the art's highest part (warm, same as greybox). Count unchanged: 4 street + 8 den lanterns = 12 lights, budget 16 (tested via `mapCost(30,30).lights`). No code change needed.

## Budget (WorldKit.mapCost(30, 30))
| | before | now | budget |
|---|---|---|---|
| greybox den parts | 105 | 106 | 110 |
| greybox map parts | 851 | 859 | 900 |
| map instances | 1943 | 1975 | 2100 |
| map lights | 12 | 12 | 16 |
| map guis | 248 | 256 | n/a |
| den parts with art | 150 | 156 | 160 |
| map parts with art | 1249 | 1297 | 1300 |
With-art headroom is now 3 parts: the world-builder must keep every other art piece at or below its artParts, and the stall at 5 meshes or fewer. Studio live: 8 stalls found, den build 163 parts for 8 dens at start (no budget warning printed).

## Verify
`lune run tests/run.luau` (764 passed, 0 failed), `stylua src tests tools`, `selene src` (0/0), `luau-analyze src/Shared/*.luau src/Shared/Data/*.luau` (clean). Studio mirror: Rojo is connected and synced; WorldKit 11371/1482941762, Plots 7585/2633310637, DenWorldService 22602/1712258407 all match the files (length + hash per handoff 43). Play: no errors from this change; Output shows only the existing "ContentId rbxassetid://203785492 ... Asset type does not match requested type" lines (not from the stall).

## Open questions / left
- Client: wire `ShopPrompt.Triggered` to open Shop (ui-builder).
- World-builder: Studio-built `ServerStorage.WorldKit.shop_stall` template (<= 5 parts, 8 x 4 footprint, bottom-centre pivot, front -Z; keep the green accent; no label needed in art since the greybox SurfaceGui is on the hidden placeholder, so add a SHOP sign mesh/text in the art) plus the D2 templates.
- Not committed. Draw calls and triangles still need Shift+F2.
