# Handoff 104: producer, overnight cycle (pre-final step 1, batch F)

2026-12-01. Replaces `103-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch F (`evidence/fixlist-100-F.md`, screenshots `evidence/fixlist-100-F-*.jpg`):
- **25 PASS**: tutorial den steal on a fresh memory profile; hint "Hold Grab to take it!", button "Grab / Hold to grab".
- **24 PASS**: real server refusal. Method: from the Server datamodel fire DenChanged to the client with a copy of the real DenState and glow 9999 (HUD 9.9K, Upgrade enabled); server profile at 14 Glow refuses "Need 486 more Glow". Line set at 2.00 s, reverted at 6.11 s (4.1 s); reproduced twice.
- **36, 37 NOT RUN**: Shop close and Den button clicks did not register; source only (rebirthWhy "Start your den over with +{pct} Glow, forever"; confirm card mentions spots/Bag/Vault). Needs a rebirth-eligible profile for the confirm card.
- No bugs, only the usual three `rbxassetid://203785492` warnings. Ticked 24, 25. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.
- The playtester ran out of turns at 79 tool calls for 4 rows; keep batches to 2–3 rows.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch G** (evidence `evidence/fixlist-100-G.md`): 36, 37, 38. Give the profile enough Glow / den level to be rebirth-eligible through the test hook earlier batches used; open the Den panel with Studio's Den button (wait ~1.5 s after each click; screenshots lag one action) or by setting the panel open from the client if clicks fail. Screenshot the Rebirth reason line at 801×413 and the confirm card.
2. **Batch H**: `handoff/100-ui.md` checks (six new strings, event pill "{time} left", rebirth pct/pads); **batch I**: 49, 50, 53; **batch J**: 54, 55; **batch K**: 39, 40, 41, 42, 51, 52 (39–42 may need the owner's Kenney import — mark NOT RUN if so).
3. Failures → ui-builder, one fix round each. Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches, full review 23, Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47.
- `stealHome` is claimed only by the tutorial den (`TutorialDen.luau`). `execute_luau` cannot reach DataService's module copy.
- Next numbers: review 23, handoff 105, first-timer 23.
