# F18 step 3: Studio-built templates (no external assets)

2026-12-01. World-builder. Templates are Roblox Parts only (Block, Cylinder, Ball), SmoothPlastic, flat colours from
the style bible (navy 0B1026, indigo 1B1F3B, slate 2E3552, plus one accent per piece), no scripts, no prompts, no
meshes, no textures. Each is a Model under `ServerStorage.WorldKit.<id>`, pivot at (0,0,0) = bottom centre, front -Z,
parts Anchored/CanCollide off. Kit.luau finds them first (no assetId needed).

## Seam and Rojo
`default.project.json` maps only ReplicatedStorage.Shared, ServerScriptService.Server and StarterPlayerScripts.Client.
ServerStorage is not in it, and the DataModel root has no `$path`, so Rojo ignores unknown instances: `rojo serve` does
not wipe `ServerStorage.WorldKit`. The templates live only in the place file (saved via save_place, cloud version 17 of
the test place). They are NOT in git. Re-run the build if the place is ever rebuilt from scratch.

## Piece table
| piece | role | template parts | ceiling | look |
|---|---|---|---|---|
| shop_stall | Anchor 8x4 | 5 | 5 | slate counter, green SHOP sign board (placeholder SurfaceGui text lands on it), cream awning, 2 posts |
| ground | Anchor 320x240 | 3 | 4 | navy slab, slate street strip (72 wide), lighter centre lane |
| trap_slow_puddle | Anchor 6x6 | 2 | 2 | blue disc + lighter ripple disc |
| trap_net | Anchor 6x6 | 2 | 2 | two crossed tan rope bars (X) |
| trap_sprinkler | Anchor 6x6 | 2 | 2 | blue splash disc + nozzle cylinder |
| trap_alarm_moth | Anchor 6x6 | 2 | 2 | pale-yellow wing slab + indigo body |
| guard | Anchor 3x3 | 3 | 3 | red body, cream ball head, yellow lantern in front (scales x1.3 to the 3x3 footprint) |
| barrel | Decor | 2 | 2 | brown cylinder + slate band |
| crate_stack | Decor | 3 | 3 | two crates + a rotated one on top |
| mailbox | Decor | 2 | 2 | slate post + red box |
| den_border | Anchor, keepAnchor | 0 (greybox) | 1 | left greybox, see below |

Left greybox: **den_border**. The seam scales art uniformly to the anchor's X/Z footprint, and the four strips have
different aspect ratios (56 x 0.6 and 0.6 x 54.8). One art model cannot fit both, and the visible anchor strip
(it turns red in a Lockdown) already is the look. No budget spent.

## Spawn view
`evidence/F18-art-spawn.jpg` (801x413 device, capture 1208x558): the SHOP sign (den 1 stall, 54 studs ahead-left of the
spawn pad) and the onboarding hint banner ("Lockdown / Tap it to lock raiders out for a while") are both in frame in
the first capture after Play started (about 10 s of wall time including tool latency; no stopwatch, the HUD hint was
already up). From the spawn the stall is small and mostly the white SHOP text reads; at 54 studs the cream awning is a
thin light strip. Closer in it reads as a stall. `evidence/F18-art-overview.jpg`: camera (0,120,140) at (0,0,-10).

## Budget (note 26: draw calls under ~1,000, triangles under ~1,000,000, frame 16.67 ms)
Live Play (Den1 at 7 pads, 8 dens): 249 parts (239 visible), 749 instances, 59.97 fps (physics fps counter), no new
errors (only the existing rbxassetid://203785492 type-mismatch lines).
30-pad worst case, WorldKit.mapCost rules (30 pads, 30 critters, 8 dens), greybox 859 parts / 1975 instances:
- plus 8 stalls x 5 art parts = +40, ground +3, barrel 2 + crate 3 + mailbox 2 = +7
- = about 909 parts, about 2,030 instances (budget 2,100), lights 12 (budget 16)
- With-art ceiling budget 1,300 parts (1,297 priced): 391 parts of headroom for the 19 Kenney pieces' meshes, which
  are priced at their artParts already, so the total stays at or under 1,297 when they land.
Parts are all primitives: triangles are tiny (a few thousand map-wide); parts are not draw calls (batched by material).
Draw calls and triangles: not readable through the API (Shift+F2 only, owner on a device).
