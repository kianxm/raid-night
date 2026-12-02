# Handoff 108: producer, overnight cycle (pre-final step 1, batch J)

2026-12-01. Replaces `107-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch J (`evidence/fixlist-100-J.md`, screenshots `evidence/fixlist-100-J-1..5-*.jpg`), ~801×413.
- **Row 54 FAIL in part**: toast sits at the bottom, clear of the "Haunted Moon" title; "Earned today: 100 of 600" labelled; Mew card says "You got it!"; no "tier" on screen. Still wrong: Moon Egg card "A normal egg with a bonus look" (`src/Client/Hud/Strings.luau` eventEggNote ~line 444); a stray `{tier}` placeholder ~line 447 renders as "Secret" (tidy it).
- **Row 55 ticked**: pill hides while Egg odds or the Event panel is open, back on close. Shop menu NOT RUN (strip clicks missed), folded into the final run.
- **Row 61 extra**: `Menu.Event.Close` and `Hud.OddsPanel.Close` X buttons did not respond to clicks again; the playtester restarted Play to recover.
- **Setup slip**: `StudioMemoryProfiles` was not set, so the run used the owner's test-place profile (user 11086525754; +100 Moon Shards, 43 to 143, may have saved). Test place only, not live. Listed on BOARD under "Only the owner can". Every playtester brief must set ServerStorage `StudioMemoryProfiles = true` before Play.
- Output: only the three known `rbxassetid://203785492` warnings. Event switches cleared; Studio stopped. No `src/` changes this cycle.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **Playtester batch K** (evidence `evidence/fixlist-100-K.md`): rows 39, 40, 41, 42, 52 of `design/F15-fixlist.md` (39–42 likely need the owner's Kenney import: mark NOT RUN if so and spend the run on 52). Brief: set `StudioMemoryProfiles = true` before Play; use instance paths if coordinate clicks miss; max ~40 tool calls.
2. **ui-builder, one fix round** on rows 49, 54 (string), 60, 61 (event shop fold, Close X hit areas on `Menu.Event.Close` and `Hud.OddsPanel.Close`, "×") plus any batch K failure. Files: `design/F15-fixlist.md`, `handoff/98-ui.md`, `evidence/fixlist-100-I.md`, `evidence/fixlist-100-J.md`. Then a playtester re-check of those rows.
3. Re-tests F02, F24, F15 and first-timer 23 (handoff 97 step 2), then the final stage (all `tests/SCENARIOS.md` in batches incl. folded checks: row 50 rest (tall-eared reveal, dim-brown contrast), pill no-goal case, pill hides on Shop, "Click Raid" hint, Moonlit "x2 Glow"; full review 23; Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413.
- Hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). Event setup: `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"`.
- Coordinate clicks often miss; `moveTo`/clicks by instance path work. Batch J: 59 tool calls for 2 rows.
- Next numbers: review 23, handoff 109, first-timer 23.
