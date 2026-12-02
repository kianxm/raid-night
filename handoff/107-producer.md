# Handoff 107: producer, overnight cycle (pre-final step 1, batch I)

2026-12-01. Replaces `106-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch I (`evidence/fixlist-100-I.md`, screenshots `evidence/fixlist-100-I-*.jpg`). Memory-only profile, 801×413; switches cleared after; Studio client files matched the repo by length.
- **Row 49 FAIL**: tag hidden at spawn (critter 38 studs away, tag shows within 14); once in range the front-view tag sits on the 3D SHOP sign (Fuzz Owlet, UFO Hamster). HUD buttons and joystick clear.
- **Row 50**: reveal framing clear of the COMMON tab on Fuzz Owlet and Sock Moth (tall-eared species not hatched); dim-brown contrast NOT RUN. Left open, folded into the final run.
- **Row 53 ticked**: Shiny hatch, chip below viewport, "Shiny! x1.5 Glow", "Shiny chance: 30%". Moonlit "x2 Glow" not seen (folded into the final run).
- **New row 61**: event shop Buy below the fold (scrolled by script), event Close did not respond to two clicks, "x" vs "×".
- Output: only the three known `rbxassetid://203785492` warnings. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch J** (evidence `evidence/fixlist-100-J.md`): fixlist rows 54, 55 in `design/F15-fixlist.md` (event setup as batch H: ServerStorage `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"`, shards via `EventTestHook` "grant"). Max 2 rows; tell it to use `moveTo` with instance paths if coordinate clicks miss.
2. **Batch K**: 39, 40, 41, 42, 52 (39–42 may need the owner's Kenney import — mark NOT RUN if so).
3. Failures + rows 49, 60, 61 → ui-builder, one fix round (files: `design/F15-fixlist.md`, `handoff/98-ui.md`, the relevant evidence). Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches incl. the folded checks: pill no-goal case, "Click Raid" hint, Moonlit "x2 Glow", tall-eared reveal, dim-brown contrast; full review 23; Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47; ~1.5 s per click.
- Profile hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). `execute_luau` cannot reach DataService's module copy.
- Batch H: 29 tool calls for 3 checks. Batch I: 87 tool calls for 3 rows, hit the 50-turn limit; keep batches to 2–3 rows. Coordinate clicks did not land for the batch I playtester; `moveTo` with an instance_path worked.
- Next numbers: review 23, handoff 108, first-timer 23.
