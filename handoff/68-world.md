# Handoff 68 - world-builder, F18 step 3 (Studio-built templates)

Details: `evidence/F18-art.md`. No scripts edited, not committed. Place saved (test place, cloud version 17).

## Done
Templates built from Parts under `ServerStorage.WorldKit` (D2): shop_stall, ground, trap_slow_puddle, trap_net,
trap_sprinkler, trap_alarm_moth, guard, barrel, crate_stack, mailbox. Kit logs "kit art for 5 pieces" in the main map
(ground, shop_stall, barrel, crate_stack, mailbox); the 4 traps and guard load in the pocket den.
ServerStorage is not Rojo-managed (default.project.json has no ServerStorage; DataModel root has no `$path`), so Rojo
will not wipe it. The templates exist only in the saved place, not in git.

| piece | template parts | ceiling |
|---|---|---|
| shop_stall | 5 | 5 |
| ground | 3 | 4 |
| trap_slow_puddle | 2 | 2 |
| trap_net | 2 | 2 |
| trap_sprinkler | 2 | 2 |
| trap_alarm_moth | 2 | 2 |
| guard | 3 | 3 |
| barrel | 2 | 2 |
| crate_stack | 3 | 3 |
| mailbox | 2 | 2 |
| den_border | greybox | 1 |

den_border stays greybox: uniform scaling to the footprint cannot fit strips of two different aspect ratios, and the
anchor stays visible (keepAnchor) and turns red in a Lockdown anyway.

## Still waits for the owner's Kenney import (GLB, `assets/kits/kenney-fantasy-town-kit/files/Models/GLB format/`)
den_base `planks.glb`; pad, pad_locked, den_spawn, pocket_pad `planks-half.glb`; vault_door `wall-wood-door.glb`;
plaza `road.glb`; lamp_post `lantern.glb`; trap_trapdoor `planks-opening.glb`; bench `stall-bench.glb`;
fence_segment `fence.glb`; rock_cluster `rock-large.glb` + `rock-small.glb` + `rock-wide.glb`; shrub `hedge.glb`;
tree_small `tree.glb`; wheelbarrow `cart.glb` (partial, heavy, prefer a Studio build); den_sign `planks.glb`
(partial); pocket_floor `planks.glb`; pocket_wall `wall-wood.glb`; escape_gate `fence-gate.glb`.
Import each as a Model named exactly the piece id under ServerStorage.WorldKit (pivot bottom centre, front -Z,
at or under its artParts), or give uploaded asset ids for the scripter to fill. The stall, ground and the rest above
will not conflict.

## Notes
- Spawn view: SHOP sign and the onboarding hint banner both in frame in the first capture (about 10 s, not stopwatched).
  At 54 studs the stall is small; consider a bigger or closer stall or a next-goal marker on the path (scripter).
- Budget: about 909 parts and 2,030 instances at 30 pads (with-art budget 1,300 / 2,100); live 249 parts, ~60 fps.
- Output: no new errors. Draw calls and triangles not readable; Shift+F2 needed.
