# F18 greybox evidence (world-builder, step 1 of 3, 2026-12-01)

Screenshots (Studio Play, Device Simulator iPhone XR touch; the capture tool returns 1208x558, same view as 801x413):
- `evidence/F18-greybox.jpg`: spawn view. Third person behind the player on the den spawn pad, own den ahead.
- `evidence/F18-greybox-overview.jpg`: camera (0,120,140) looking at (0,0,-10): far row of 4 dens, plaza (blue-violet disc with spawn marker), near row of 4 dens, 4 street lamps. Taken in Play with the screen_capture camera override.
Play was stopped afterwards. No game script, no place content changed (probe objects deleted, MaterialService.AssistantMaterials removed).

Observations (greybox): everything is flat neon-edged slabs. Within 10 s of spawn the HUD shows Buy Egg, Collect, Shop, Lockdown; in the world there is no shop stall or next-goal marker (only the dim NextPad inside the den, not visible in the spawn shot). Plaza is empty except its spawn disc: nothing for sale there yet.

## Piece table (WorldKit.Pieces; "parts" = greybox parts, "art" = artParts ceiling)
Footprints from Plots.Layout (plotSize 56, padSize 5, plazaRadius 24) and the build code.

| Piece id | Role | What / greybox size (studs) | parts/art | Where used |
|---|---|---|---|---|
| den_base | Anchor | Den floor, Part 56 x FLOOR_H x 56, indigo | 1/4 | den (DenWorldService.buildDen) |
| den_border | Anchor, keepAnchor | 4 neon strips 0.6 thick x 0.5 high, 56 long (sides 54.8), accent colour; turn red in Lockdown | 1/1 each | den |
| pad | Anchor | Pad 5 x 0.4 x 5, slate tint; 30 pooled per den, grid 6 wide, pitch 6 x 7, front row z=17; has StealPrompt (RaidService) | 1/1 | den pads |
| pad_locked | Anchor | NextPad 5 x 0.2 x 5, ghost, dim accent; sits on the next pad to unlock | 1/1 | den pads |
| den_spawn | Anchor | Spawn 5 x 0.1 x 5 neon, at den-local z=-18 | 1/1 | den |
| den_sign | Anchor, keepAnchor | Sign 16 x 3.5 x 0.4 at y=FLOOR_TOP+7, z=-26; owner-name SurfaceGui on Front | 1/3 | den |
| vault_door | Decor | 6 x 8 x 1 door + neon trim 6.4 wide; at local (15,-24) | 2/4 | den props |
| lamp_post | Decor | Post + neon head + PointLight; den Lantern (local -15,-24, 7 tall) and 4 StreetLamps (9 tall, at x=+-68, z=+-34) | 2/3 | den, street |
| ground | Anchor | Ground 320 x 2 x 240, navy | 1/4 | map |
| plaza | Anchor | Cylinder, diameter 48, height FLOOR_H, slate; centre of map | 1/6 | plaza |
| barrel, bench, crate_stack, fence_segment, mailbox, rock_cluster, shrub, tree_small, wheelbarrow | Decor, 0 greybox | Street props; appear only when art exists; spots in WorldKit.PropSpots (bench 0,31; mailbox -40,31; barrel 40,-31; crate_stack -140,30; wheelbarrow 140,-30; fence_segment -150,0; rock_cluster 150,0; shrub -100,-31; tree_small 100,31) | 0/2-3 | street/map ends |
| trap_slow_puddle, trap_net, trap_sprinkler, trap_alarm_moth, trap_trapdoor | Anchor | Pocket trap disc, Part 6 x 0.3 x 6 (trapRadius 3), colour per kind, ghost; pivot y=0.15 | 1/2 each | pocket dens (raid) |
| pocket_floor | Anchor | 72 x 2 x 72 | 1/4 | pocket |
| pocket_wall | Anchor | 72 x WALL_HEIGHT x 2, 4 walls, front faces pocket centre | 1/3 | pocket |
| escape_gate | Anchor, keepAnchor | 10 x 10 x 1 neon, 0.4 transparent (gateRadius 5), z=half-1.5, y=5 | 1/3 | pocket |
| pocket_pad | Anchor | 8 x 0.4 x 8, StealPrompt child | 1/1 | pocket |
| guard | Anchor | 3 x 5 x 3 red neon, moves via Kit.pivot | 1/3 | pocket |

"Pads" in the task = pad, pad_locked. "Traps" = the 5 trap_* pieces (pocket dens only, not the home den). Plaza and ground are map-level.

## Seam rules (Kit.luau)
Lookup order for piece `name`: (1) `ServerStorage.WorldKit.<name>` (Model or BasePart; a BasePart is wrapped into a Model), (2) `WorldKit.Pieces[name].assetId` loaded by `Kit.preload()` via InsertService:LoadAsset (first child; ~0 today, ids filled by the scripter), (3) greybox. Failed load: warn once, greybox.
- Template cached; each use clones it, renames the clone "Art".
- prepare(): destroys every LuaSourceContainer; every BasePart Anchored=true, CanTouch=false, CastShadow=false; for Anchor art also CanCollide=false, CanQuery=false (Decor art keeps collision/query as authored).
- Anchor pieces (`Kit.dress(anchor, name, base?, footprint?)`): the placeholder part is ALWAYS built and stays the gameplay object (collides, prompts hang off it: StealPrompt, SurfaceGui, attributes like PadIndex, code reads its CFrame/Size/Color). Art is parented to the anchor as child Model "Art", uniformly scaled by min(footprint.X/ext.X, footprint.Z/ext.Z) (Y follows, so height is free), pivot placed at the anchor's bottom centre (anchor.CFrame * (0,-Size.Y/2,0)). The anchor then gets Transparency=1 unless keepAnchor (den_border, den_sign, escape_gate stay visible under the art). Colours code sets on the anchor (border red in Lockdown, accent) only show if keepAnchor; for non-keep pieces art colours are the final look.
- Pivot convention: bottom centre of the footprint; -Z LookVector (front) faces the street (dens) or the escape gate (pockets); wall art faces the pocket centre. Model needs a sane pivot (PrimaryPart or bbox centre set to bottom-centre) and extents with X,Z > 0.
- Plaza: cylinder anchor lies on its side, so dress() gets explicit base CFrame (0, GROUND_TOP, 0) and footprint 48 x FLOOR_H x 48. Art must be a flat upright disc; never move with pivot().
- Kit.pivot(anchor, cf) moves anchor and art together (traps, guards, NextPad).
- Decor pieces (`Kit.decor(name, parent, cframe, build)`): art Model pivoted to cframe (bottom centre), NOT scaled; build() fills the greybox only when no art. So Decor art must be authored at final stud size. Street props: spawned only if Kit.has(piece). vault_door and lamp_post: lamp_post greybox includes the PointLight; art has none (the lamp() helper in DenWorldService adds lights only for the greybox path; check with the scripter whether light survives, 4 street + 8 den lamps vs mapLights 16).
- Nothing inside art is read by code: no hitboxes, prompts or attributes are expected inside templates. Scripts inside art are deleted.
- Dens are Atomic streamed Models; art parts count toward artParts ceilings (MeshParts).

## Import probe (can an agent bring a local .glb/.fbx/.obj into Studio?)
Answer: NO.
- `insert_asset` with a local path: `Invalid asset ID: /Users/.../banner-red.glb` (takes numeric Roblox asset ids only).
- `execute_luau` `AssetService:CreateMeshPartAsync(Content.fromUri("file://" .. path))` and with the raw path: `Failed to load mesh asset.` (it accepts only uploaded rbxassetid content; no disk access).
- `StudioService:PromptImportFile` is interactive (a file dialog; owner-only). It made one execute_luau call time out; Studio stayed alive and later calls worked. Not retried.
- Roblox upload from Open Cloud (`open_cloud_invoke`, `upload_image` are image/cloud tools) not tried for meshes: uploading a model needs an API key/owner action; per CLAUDE.md nothing here publishes or spends. Route: owner imports kit GLBs via Studio 3D Importer (or Asset Manager bulk import), or provides uploaded asset ids; then the scripter fills assetId / templates go in ServerStorage.WorldKit.
- Local kit: assets/kits/kenney-fantasy-town-kit/files/Models/{GLB format,FBX format,OBJ format}, 168 GLB files (e.g. banner-red.glb).

## Generators (one tiny test each, all deleted afterwards)
- `generate_procedural_model` (segmentation none): WORKS. Produced a ProceduralModel "ToyWoodenBarrel" with 186 BaseParts: far over the 2-3 part art ceilings, so not usable as is.
- `generate_mesh` (maxTriangles 500, size 3): WORKS. Produced one Model with 1 MeshPart (a textured mesh; triangle count not readable via API). Fits the artParts ceilings; quality for the style bible untested here. Costs generation credits/time, asynchronous.
- `generate_material`: WORKS (returned BaseMaterial Slate, name F18Probe; created MaterialVariants in MaterialService.AssistantMaterials, removed).
Cleanup verified: Workspace has only Camera, Terrain, SpawnLocation, Baseplate; MaterialService empty.

## Budget (Play, Den1 at 7 pads, other dens at starting pads)
Measured live (server): Workspace parts 191 (World 171, Den1 34, Dens 2-8 18 each, plus baseplate/spawn/character), instances 655, lights 18 (10 street/den lamp + others incl. gear/character), MeshParts 16, Heartbeat ~58 fps in Studio. Draw calls / triangles are not readable by API here (Stats.DrawCalls not accessible); the Shift+F2 stats overlay is an owner/GUI read.
Seeding a 30-pad den was not done (would write game state); computed with the live WorldKit module instead (`WorldKit.mapCost(30, 30)`, 8 dens, 30 pads, 30 critters each):
| | parts | instances | lights | guis |
|---|---|---|---|---|
| Greybox, one den | 105 (budget 110) | 240 (260) | 1 | 31 |
| Greybox, whole map | 851 (900) | 1943 (2100) | 12 (16) | 248 |
| With art at ceilings, one den | 150 (160) | 285 | | |
| With art at ceilings, whole map | 1249 (1300) | 2350 | | |
| Pocket den, 10 pads 6 traps 3 guards | 35 greybox / 85 with art (170) | | | |
Note 26's example ceilings: under about 1,000 draw calls and 1,000,000 triangles on the example baseline device (an illustration, not a rule); particles 100/s per emitter on mobile. Parts are the proxy: 1249 with art is below 1,300 but only about 50 parts of headroom (4 percent); art MeshParts are heavier than primitive parts, so keep each ceiling and use few unique meshes/textures (one atlas) so the 8 dens batch. Each piece at the max stays well under 1M tris if kit pieces average under 500 tris: 1249 x 500 = 625k worst case.

## What is left
1. asset-librarian: LEDGER rows + the owner-import list (see assets/F18-kit-map.md already drafted by the librarian) since an agent cannot import.
2. Owner (or approved asset ids): import to Roblox, return asset ids.
3. world-builder step 3: place templates under ServerStorage.WorldKit.<id> (or scripter fills assetId), recolour to the style-bible palette, add shop stall + next-goal marker on the spawn path, remeasure parts and Shift+F2 draw calls/triangles at 801x413.
4. Decision for the scripter: Decor lamp_post art has no PointLight; vault_door/props art is not scaled.
