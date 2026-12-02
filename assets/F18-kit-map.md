# F18 world kit map

One kit family for the whole game: **Kenney Fantasy Town Kit**, CC0.

- Page: https://kenney.nl/assets/fantasy-town-kit
- Licence: CC0. Confirmed on the page on 2026-12-01 ("CC0", links to the CC0 1.0 deed).
- Unpacked to: `assets/kits/kenney-fantasy-town-kit/files/` (git-ignored). Inside: 167 GLB, 167 FBX, 167 OBJ (with MTL), one shared `Textures` folder of PNGs, plus HTML, MD and TXT docs and URL shortcuts. No `.lua`, `.luau`, `.rbxm`, `.rbxmx`, `.js`, `.py`, executables or other script types. The unpack skipped nothing (`SKIPPED.txt` is absent).
- Note: `assets/kits/kenney-fantasy-town-kit/SOURCE.md` was written by the fetch on 2026-11-30 (it was already on disk when F18 started, so it was not re-fetched). Its licence line says CC0 and was re-checked today on the page. Its "0 MB" size is a rounding artefact of the script.
- Triangle counts: measured by counting `f` lines in the OBJ files. Every face is a triangle, so the number is the triangle count. Model files are GLB in the Roblox import path; use GLB, not FBX.
- Style fit: low-poly, chunky, toy-like; shares one palette texture, so recolour with `Color` tint (night navy `#0B1026`, slate `#2E3552`) rather than new textures. The kit is medieval-fantasy, not night town; the tint and the lamp light do the night work.

## Mapping (all 29 ids in `src/Shared/WorldKit.luau`)

File paths are under `assets/kits/kenney-fantasy-town-kit/files/Models/GLB format/` unless noted. Tris = triangles from OBJ.

| Piece id | Role | Kit file(s) | Why it fits | Tris | Match |
|---|---|---|---|---|---|
| den_base | Anchor | `planks.glb` | Wooden deck boards: a den floor, tinted slate | 192 | good |
| pad | Anchor | `planks-half.glb` | Low plank platform for a critter to sit on | 168 | good |
| vault_door | Decor | `wall-wood-door.glb` | Solid wood door in a wall section | 556 | good |
| plaza | Anchor | `road.glb` tiled (or `planks.glb` tiled) | Flat paved square tile | 24 | good |
| lamp_post | Decor | `lantern.glb` | Street lantern on a post; its light is the lamp | 316 | good |
| trap_slow_puddle | Anchor | none | No puddle in kit | - | none: primitive flat disc (slate blue) or Studio `generate_mesh` |
| trap_net | Anchor | none | No net in kit | - | none: primitive or `generate_mesh` |
| trap_sprinkler | Anchor | none (`fountain-center.glb` is 6 tris, unusable) | No sprinkler | - | none: primitive or `generate_mesh` |
| trap_alarm_moth | Anchor | none | No moth or alarm | - | none: primitive or `generate_mesh` |
| trap_trapdoor | Anchor | `planks-opening.glb` | Floor planks with a gap: reads as a trapdoor | 288 | good |
| barrel | Decor | none | No barrel in kit | - | none: primitive cylinder with bands, or `generate_mesh` |
| bench | Decor | `stall-bench.glb` | Wooden bench | 360 | good |
| crate_stack | Decor | none | No crate in kit | - | none: primitive stacked boxes, or `generate_mesh` |
| fence_segment | Decor | `fence.glb` | Plain wooden fence section | 168 | good |
| mailbox | Decor | none | No mailbox | - | none: primitive post and box, or `generate_mesh` |
| rock_cluster | Decor | `rock-large.glb`, `rock-small.glb`, `rock-wide.glb` | Three rocks grouped | 968 (total) | good |
| shrub | Decor | `hedge.glb` | Low bush block | 108 | good |
| tree_small | Decor | `tree.glb` | Small round tree | 336 | good |
| wheelbarrow | Decor | `cart.glb` | Closest is a cart, not a wheelbarrow; heavy for a prop | 832 | partial: prefer `generate_mesh` |
| ground | Anchor | none | No terrain tile in kit | - | none: Roblox Terrain or flat Part (not a kit piece) |
| den_border | Anchor | none | No thin strip in kit; keepAnchor, so it stays visible | - | none: primitive thin strip |
| pad_locked | Anchor | `planks-half.glb` | Same pad, recoloured dim | 168 | good |
| den_spawn | Anchor | `planks-half.glb` | Spawn plate; placeholder reuse | 168 | good |
| den_sign | Anchor | `planks.glb` as board (partial) | Wood board backing; SurfaceGui stays on the anchor | 192 | partial: primitive board also fine |
| pocket_floor | Anchor | `planks.glb` | Wood floor of the pocket den | 192 | good |
| pocket_wall | Anchor | `wall-wood.glb` | Plain wood wall section | 64 | good |
| escape_gate | Anchor | `fence-gate.glb` | Gate with an opening | 688 | good |
| pocket_pad | Anchor | `planks-half.glb` | Same pad as the den | 168 | good |
| guard | Anchor | none | No character in kit | - | none: avatar rig (`auto_setup_avatar`) or `generate_mesh` |

## Gaps (no good match in this kit)

trap_slow_puddle, trap_net, trap_sprinkler, trap_alarm_moth, barrel, crate_stack, mailbox, guard, ground, den_border. Partial only: wheelbarrow, den_sign.

Fallback order for each gap: (1) a primitive greybox in the palette (no asset, no licence); (2) Roblox `generate_mesh` with a few hundred triangles, Studio-generated so no external licence (owner approves per the ledger rules). A second CC0 family (for example a Quaternius prop pack for barrels, crates and mailboxes) would close most gaps, but the task asks for one family, so that is a follow-up for the producer, not this feature.

## Budget check

The map uses the files above at their triangle counts. Largest single file: `cart.glb` (832) and `fence-gate.glb` (688). All well under the Common budget of 1,500 and Rare budget of 3,000 in the style bible. Each piece's art is one copy, duplicated by reference, so draw-call batching is the limit to watch on phone, not triangles.

## Status

Ledger row added as "proposed (producer to approve)". Nothing is approved, inserted or uploaded. `WorldKit.luau` is not changed: assetIds stay 0 until the owner approves a kit and an import is made in Studio.
