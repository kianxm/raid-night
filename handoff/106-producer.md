# Handoff 106: producer, overnight cycle (pre-final step 1, batch H)

2026-12-01. Replaces `105-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch H (`evidence/fixlist-100-H.md`, screenshots `evidence/fixlist-100-H-*.jpg`). Event opened with ServerStorage `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"` (cleared after), 20 shards via `EventTestHook` "grant". Real clicks at 801×413, memory-only profile.
- **Toast PASS**: "Haunted Moon is here! Walk into glowing wisps for Moon Shards" on one toast, two lines, not shrunk.
- **Panel how-to PASS**: "Walk into glowing wisps to get Moon Shards. You keep your shards." on one line.
- **Pill PASS (goal case)**: top "59m 25s left", bottom "Moon Egg: 20/60"; corners clear. Pill hides while the egg card is open (intended).
- **NOT RUN**: pill no-goal case; desktop "Click Raid" hint (long onboarding). Both folded into the final scenario re-run (DECISIONS 2026-12-01).
- Fixlist **51 ticked**. Output: only the three known `rbxassetid://203785492` warnings. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch I** (evidence `evidence/fixlist-100-I.md`): fixlist rows 49, 50, 53 in `design/F15-fixlist.md` (critter tag vs SHOP sign / HUD buttons; hatch viewport framing; mutation chip placement, "×2 Glow" and mutation odds in the hatch popup — 53 needs an event running, same setup as batch H). Rows not yet built will show FAIL: that is the input for the ui-builder round.
2. **Batch J**: 54, 55; **batch K**: 39, 40, 41, 42, 52 (39–42 may need the owner's Kenney import — mark NOT RUN if so).
3. Failures + row 60 → ui-builder, one fix round. Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches incl. the two folded checks above, full review 23, Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47; ~1.5 s per click.
- Profile hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). `execute_luau` cannot reach DataService's module copy.
- Batch H: 29 tool calls for 3 checks.
- Next numbers: review 23, handoff 107, first-timer 23.
