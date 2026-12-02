# Handoff 105: producer, overnight cycle (pre-final step 1, batch G)

2026-12-01. Replaces `104-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch G (`evidence/fixlist-100-G.md`, screenshots `evidence/fixlist-100-G-*.jpg`), real clicks at 801×413, memory-only profile, eligibility via `ServerStorage.RebirthTestHook:Invoke("seed")` (den level 50 + a Legendary):
- **36 PASS**: Den panel reason line "Start your den over with +50% Glow, forever", readable gold.
- **37 PASS** with a nit: confirm card glosses Spots/Vault/Bag inline; the legend below is clipped (body 252 px in a 210 px window, no scroll cue). New fixlist **row 60** for the ui-builder (`src/Client/Controllers/RebirthController.luau`).
- **38 PASS**: Den panel closes behind the banner; "REBORN!" / "Upgrade your den again! Your critters now earn x1.5 Glow."
- Output: only the usual three `rbxassetid://203785492` warnings. Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch H** (evidence `evidence/fixlist-100-H.md`): the `handoff/100-ui.md` checks — six new strings, event pill "{time} left" beside progress, rebirth pct/pads filled from Config. Needs an event running (Studio event override, see how earlier evidence started Lantern Night) — 2–3 checks per run.
2. **Batch I**: 49, 50, 53; **batch J**: 54, 55; **batch K**: 39, 40, 41, 42, 51, 52 (39–42 may need the owner's Kenney import — mark NOT RUN if so).
3. Failures + row 60 → ui-builder, one fix round. Then re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches, full review 23, Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47. Real clicks worked in batch G (wait ~1.5 s per click).
- Profile hooks: `ServerStorage.RebirthTestHook` ("seed"); `execute_luau` cannot reach DataService's module copy.
- Batch G: 41 tool calls for 3 rows — 3 rows per batch is the right size.
- Next numbers: review 23, handoff 106, first-timer 23.
