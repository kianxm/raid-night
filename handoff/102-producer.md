# Handoff 102: producer, overnight cycle (pre-final step 1, batches A–D)

2026-12-01. Replaces `101-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester checked code-only fixlist rows (`design/F15-fixlist.md`) in four batches:
- **A** (`evidence/fixlist-100-A.md`): 33, 34 PASS. 22 not runnable (client always TouchEnabled). 23 portal text PASS.
- **B** (`evidence/fixlist-100-B.md`): 23 FAIL — result card Critters button threw "attempt to call a nil value" (stylua had merged `hideResult()` with the next `(require…)` line). Fixed by ui-builder (`handoff/102-ui.md`; no other such hazard in `src/`).
- **C** (`evidence/fixlist-100-C.md`): 23 PASS after fix, 26 PASS, 27 FAIL ("Glow" clipped, TextFits false). Side note became row 59 (onboarding banner over the raid HUD).
- **ui-builder round 1** for 27 and 59 (`handoff/102-ui.md`): "Need {n} Glow" / "Deal: {n} Glow", orb hidden during the deal; onboarding hides while `RaidHudActive`.
- **D** (`evidence/fixlist-100-D.md`): 27 PASS, 28 PASS (tutorial played the intended way; next-goal hint stays). 59 PARTIAL: hidden during a raid seen, the return not seen (no banner at the hatch step). 24 not run (out of turns).
- Ticked (100: seen …): 23, 26, 27, 28, 33, 34. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.
- Safety: batch A's first Play ran without `StudioMemoryProfiles` on the Studio user's id (test place store, not live), stopped at once; every Play since logs DataService "memory only". Note: ProfileStore prints a generic "data will be saved" line every run; the DataService line is the one that governs.

## Decisions this cycle (DECISIONS.md, 2026-12-01)
Buy Egg copy; row 59 added; row 22 moves to the owner's PC play (BOARD "Only the owner can"); memory-profile check before every Play.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch E** (≤ 4 rows, ~45 tool calls budget; evidence `evidence/fixlist-100-E.md`): 59 (start a portal raid at the "Walk to the glowing den" step with `StudioAsyncRaids` on a stand-in den, banner hides then returns), 25 (tutorial steal: the on-screen hint and the button use the same word, "Grab"), 24 (Shop Den upgrade with server Glow below price via the batch C desync, refusal line readable > 1 s), 57/58 (notification opt-in card: capped wait, hidden when a new raid starts).
2. **Batch F**: 36, 37, 38 (rebirth wording) + `handoff/100-ui.md` checks (six new strings, event pill "{time} left" legible, rebirth pct/pads).
3. **Batch G**: 49, 50, 53, 54, 55 (critter tag, hatch framing, event UI); **batch H**: 39, 40, 41, 42, 51, 52 (stall button, den marker width, collect hint, ground, wisps, event banner).
4. Failures → ui-builder, one fix round each. Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches, full review 23, Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47.
- Playtesters hit the 50-turn limit with 5 rows; give 3–4 rows and order the cheapest first. If one stops without a report, SendMessage it to write evidence and reply.
- `stealHome` is claimed only by the tutorial den (`TutorialDen.luau`), not by a portal raid; play the tutorial to advance onboarding. `execute_luau` cannot reach DataService's module copy.
- The `rbxassetid://203785492` lines are warnings, not errors.
- Next numbers: review 23, handoff 103, first-timer 23.
