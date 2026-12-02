# 81 World: F20 critter models, batch 1 (Common)

Verdict: 8 of 9 kept in ServerStorage.CritterKit, ids in CritterModels.luau, ledger rows "proposed". pebble_toad skipped.
All generated with generate_mesh, segmentation none, size 3x3x3, async batch of 9 (about 1 min total). Each kept model:
Model > body > MeshPart body_geom, PrimaryPart set, anchored, scaled so the longest side is 1.8, pivot bottom centre. No scripts. All face -Z (checked from -Z), so no `yaw`.

| id | mesh | texture | tris | raw size | verdict |
|---|---|---|---|---|---|
| lantern_snail | 131631507234655 | 110330964187739 | 1188 | 1.64x2.11x3.00 | kept (retry 1: first try 2852 tris, over budget). Reads as a sleepy snail; shell is plain peach, not a lantern, glow comes from tier only |
| puddle_newt | 101766239908739 | 120688224563304 | 1320 | 1.58x2.15x3.00 | kept (after retry 1: first prompt hit moderation). Teal, blue back stripe, reads like a cute lizard/frog |
| sock_moth | 108092409439429 | 122919079498311 | 1496 | 3.00x2.50x1.91 | kept (after retry 1: moderation). Cream moth, purple cape instead of sock (sock wording dropped) |
| snooze_bat | 131019491420173 | 81042978878276 | 1492 | 3.00x2.47x1.26 | kept first try. Purple bat, nightcap, dozing |
| blinkbug | 114356860658103 | 137399276226233 | 1500 | 3.00x2.65x2.01 | kept first try. Round dark bug, bulb tail (white-grey, not yellow, baked) |
| crumb_rat | 119702350300444 | 93866344667528 | 1482 | 2.44x3.00x1.84 | kept (retry 1: first try was a rat in front of a huge cracker slab, rectangle silhouette). Cracker is smaller than its head now |
| button_beetle | 134409980520557 | 135567364969402 | 1480 | 1.97x1.75x3.00 | kept first try. Pink button shell, berry head |
| fuzz_owlet | 136132736836884 | 118377574155003 | 1468 | 2.70x3.00x2.19 | kept first try. Fluffy cream owl, big eyes |
| pebble_toad | none | none | none | none | SKIPPED: "Moderation failed" on three prompts (original, reworded, reworded again). The reworded retry 2 was beyond the one-retry rule because moderation, not quality, was the cause. Stays a placeholder. Try a different wording (avoid "spots"/"toad"?) later |

Prompts: all started "chunky toy-like low-poly cute ..." plus the brief's look, body plan, palette hexes, "matte flat toon"; first-try prompts added "cheeky" and "no props" where it applied. Full text in the tool calls; the generation names equal the prompts.
Asset ids sit on the generating account (same caveat as handoff/79).

## Files
- `src/Shared/Data/CritterModels.luau` (8 entries), `assets/LEDGER.md` (8 rows, proposed), `evidence/F20-commons.jpg`.
- Studio copy of CritterModels matched by byte length (2556) via Rojo.
- Checks: stylua clean, selene 0, lune 772 passed, luau-analyze 0 errors.

## Play check
CritterView.prefetch loaded all 9 (8 new plus dusk_mouse, source "mesh"); pebble_toad "placeholder". Built via CritterView.build on a pad (phone-size view): snail, newt, moth, bat, rat, owlet, mouse standing; screenshot shows rat (Shiny), Golden bat (gold, texture cleared), moth, newt. Tier glow is subtle on these at that distance. Console: no game errors (only the known rbxassetid://203785492 messages and the harness camera reset note).
Observation: dusk_mouse PrimaryPart in the kit has a rotated CFrame (look vector 0.71,0,0.71); not touched.
save_place done.
