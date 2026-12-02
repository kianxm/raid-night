# Handoff 103: producer, overnight cycle (pre-final step 1, batch E)

2026-12-01. Replaces `102-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch E (`evidence/fixlist-100-E.md`, screenshots `evidence/fixlist-100-E-*.jpg`):
- **59 PASS**: portal raid at "Walk to the glowing den" (`StudioAsyncRaids`, stand-in den -1000101); banner and marker hidden during the raid, back after the Timeout end.
- **57 PASS**: `RaidHudActive` held true, card never shown, server got `{shown=false, accepted=false}` at 90 s (MAX_WAIT_SECONDS).
- **58 PASS** on a stand-in: `RaidHudActive` set true client-side (a real raid start could not be clicked under the card); card hid, server logged the decline.
- **25 NOT RUN** in Play. Source says hint "Hold F to grab it!", button "Grab" / "Hold to grab"; must be seen at the tutorial den steal.
- **24 NOT RUN**: batch C's desync no longer works (client Glow follows the server even with DenChanged unparented), so Upgrade never showed enabled below the 500 price.
- No bugs, no Output errors (three `rbxassetid://203785492` warnings only). "memory only" line seen before every action. `StudioAsyncRaids` cleared; `StudioMemoryProfiles` left true.
- Side note (not a fixlist row yet): the Den menu button does not end a raid early; only the 3 min timeout did. Check whether a raid is meant to have an early exit (GDD/contracts) before adding a row.
- Ticked: 57, 58, 59. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md)
Row 58 accepted on the client-side `RaidHudActive` stand-in; row 24 needs a new way to get a server refusal.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch F** (≤ 4 rows; evidence `evidence/fixlist-100-F.md`): 25 (play the tutorial den steal on a fresh memory profile, screenshot hint + button at the steal step, both say "Grab"); 24 (get a real server refusal on Den upgrade another way: e.g. open Shop → Den with Glow ≥ 500, then lower the server profile's Glow through the test hook a batch used before, or tap Upgrade twice fast for a `Busy` refusal, and time the refusal line > 1 s); 36, 37 (rebirth wording).
2. **Batch G**: 38 + `handoff/100-ui.md` checks (six new strings, event pill "{time} left", rebirth pct/pads); **batch H**: 49, 50, 53, 54, 55; **batch I**: 39, 40, 41, 42, 51, 52.
3. Failures → ui-builder, one fix round each. Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches, full review 23, Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47.
- Batch E used 72 tool calls for 5 rows; keep batches at 3–4 rows, cheapest first.
- `stealHome` is claimed only by the tutorial den (`TutorialDen.luau`). `execute_luau` cannot reach DataService's module copy.
- Next numbers: review 23, handoff 104, first-timer 23.
