# 82 World: F20 critter models, batch 2 (9 Uncommon + pebble_toad)

Verdict: 10 of 10 generated, kept in ServerStorage.CritterKit, ids in CritterModels.luau, ledger rows "proposed". Every Common and Uncommon now has a model. Same method as batch 1 (generate_mesh, segmentation none, size 3x3x3, maxTriangles 1500, async). Kit setup: Model > body > MeshPart body_geom, PrimaryPart, anchored, longest side 1.8, bottom-centre pivot. All face -Z, so no `yaw`. Budget for Uncommon is ~1,500 tris; all are under.

| id | mesh | texture | tris | raw size | verdict |
|---|---|---|---|---|---|
| pebble_toad | 101062105078093 | 136089752094165 | 1500 | 3.00x2.63x2.97 | kept. Prompt "round grey stone frog with pebble bumps on its back ... glowing lime green belly" passed moderation first try (no "toad"/"spots"/"glowing spots"). Grey frog, green belly, squat. Reads as a frog, flat-ish |
| drama_possum | 95986043877430 | 104526742287581 | 1440 | 1.50x1.40x3.00 | kept after retry 1. First try read as a purple-tailed mouse (1456 tris, 77648592170971); retry "opossum, long pointed pink snout, pale tail" reads right. Small and long (0.9 x 1.8 in the kit) |
| neon_shrimp | 94994280291206 | 125216993690676 | 1484 | 2.10x3.00x0.97 | kept first try. Red shrimp with antennae and gloves, thin (0.58 deep) |
| moonquill | 119160557263798 | 123658718125497 | 1500 | 2.77x2.41x3.00 | kept first try. Hedgehog with pale quills; looks pinkish-white at a distance |
| boo_mole | 110158346392984 | 85773675561510 | 1352 | 1.96x3.00x1.87 | kept first try. Mint mole with round sunglasses, upright |
| lid_raccoon | 78097697681034 | 78100185930587 | 1472 | 1.96x3.00x2.56 | kept first try. Prompt said "round metal shield" (lid wording avoided); green disc held at chest |
| nimbus_lamb | 79591408094909 | 97048516288798 | 1500 | 2.64x2.75x3.00 | kept after moderation refusal on try 1 ("storm cloud ... grumpy lamb ... "). Reworded as "little sheep, cloud-shaped fleece", passed. Dark fluffy sheep, light blue face |
| puddle_jelly | 83932773749576 | 93644468498293 | 1456 | 2.04x3.00x2.03 | kept first try. Lilac dome, blue tendrils |
| streetlamp_frog | 85929559014066 | 86594186604324 | 1362 | 2.61x3.00x1.31 | kept after moderation refusal on try 1 ("street lamp ... buzzing"). Reworded as "lantern on a stick", passed. Green frog holding a lantern, reads well |
| wick_cat | 140408518930903 | 74643455216882 | 1300 | 3.00x1.80x1.71 | kept after retry 1. First try (101433025408524, 1414 tris) had a flame and a floating tail stick detached. Retry: black cat head with big eyes and ears plus a flame beside it; flame is still a separate shape, body is mostly head. Acceptable, not great; a later pass could try again |

Unused first-try assets: possum 77648592170971 / 132552092619813, cat 101433025408524 / 121600604942898 (deleted from the place, ids not in the game).
All prompts started "chunky toy-like low-poly cute ..." with palette hexes and "matte flat toon"; generation names equal the prompts.
Asset ids sit on the generating account (same caveat as handoff/79). Textures of fresh assets logged "Asset content representation is being generated" for a minute in Play (pebble_toad, sock_moth); they still rendered.

## dusk_mouse facing
The kit template's body_geom had a 45 degree CFrame and a PivotOffset that cancelled it, so a clone PivotTo'd to a pad showed the mouse from behind at an angle. Fixed in the kit: body_geom rotation reset, PivotOffset = (0, -height/2, 0) like the others. In Play the game builds from the mesh id (CreateMeshPartAsync), not the kit, and there dusk_mouse already faced -Z like the others (checked next to pebble_toad on a pad). No `yaw` needed.

## Files
- `src/Shared/Data/CritterModels.luau` (19 entries now; Studio copy matched by length, 4042), `assets/LEDGER.md` (10 rows, proposed).
- `evidence/F20-uncommons.jpg`: 9 Uncommons (Shiny shrimp, Golden jelly, Haunted mole, Moonlit hedgehog) plus the HUD; name labels hidden for the shot. `evidence/F20-toad-mouse.jpg`: pebble_toad and dusk_mouse side by side. Screenshots are 1208x558 (the capture tool's size, not 801x413).
- Checks: stylua clean, selene 0, lune 772 passed, luau-analyze 0 errors.

## Play check
prefetch loaded all 11 meshes (source "mesh"). Built via CritterView.build on a temporary floor, removed on stop. Console: no game errors, only the known rbxassetid://203785492 messages, the texture-generating notes above and the camera reset note. Tier glow is subtle at distance. save_place done.
