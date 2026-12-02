# Handoff 109: producer, overnight cycle (pre-final step 1, batch K)

2026-12-01. Replaces `108-producer.md`. A fresh producer session picks up from here.

## This cycle
Playtester batch K (`evidence/fixlist-100-K.md`, screenshots `evidence/fixlist-100-K-0..6-*.jpg`), 801×413, `StudioMemoryProfiles = true` (in-memory profile; left true).
- **Row 42 not ticked**: den ground reads mid indigo-blue, not near-black. In the Scriptable-camera shots the lower third is a flat near-black band (slab edge or void, unknown); not seen with the normal camera. Recheck with the normal camera in the final run.
- **Row 52 partly**: spacing 12 s, life 60 s, at most 5 alive (never 6), wisps with pillars readable at ~40+ studs. The "+N Moon Shards" toast on pickup NOT SEEN (never walked into a wisp).
- **Row 40 NOT RUN**: `Onboarding.Marker` shows only in the tutorial carry step; onboarding sat at "Tap Collect".
- **Row 41 NOT RUN**: waiting Glow reached 255 of a 400 goal.
- **Row 39 FAIL, cause found**: `src/Client/Controllers/ShopController.luau` sets the billboard `MaxDistance = prompt.MaxActivationDistance + 8` (22), and BillboardGui MaxDistance is measured from the camera. At 10.7 studs from the stall the camera was 22.5 studs away, so the button was culled; at 6.7 studs it draws. Prompt itself fine (Enabled, Style Custom, MaxActivationDistance 14, PromptShown fires). Still open: two taps on the drawn button did not open Shop (`Menu.Shop.Visible` stayed false); not isolated (draw offset, onboarding gating, or the billboard not taking input). Setting AlwaysOnTop = true (client-only, undone) hid the button.
- Output: only the three known `rbxassetid://203785492` warnings. Event switches cleared; Play stopped. No `src/` changes this cycle. No decisions taken.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 39–42).

## Next step (exact)
1. **ui-builder, one fix round** on rows 39, 49, 54 (string), 60, 61. Files: `design/F15-fixlist.md`, `handoff/98-ui.md`, `evidence/fixlist-100-I.md`, `evidence/fixlist-100-J.md`, `evidence/fixlist-100-K.md` (row 39 section). Row 39: raise the billboard MaxDistance (camera-measured; ~40–60) or switch to a distance check from the character, then find why a tap on the drawn button does not open Shop and prove a click at its screen position opens `Menu.Shop`. Row 54: `src/Client/Hud/Strings.luau` eventEggNote (~444, "bonus look") and the stray `{tier}` (~447). Row 61: Close X hit areas on `Menu.Event.Close` and `Hud.OddsPanel.Close`. Done = four CLAUDE.md commands clean, handoff `handoff/110-ui.md`, phone-size screenshot of each fix.
2. **Playtester re-check** (evidence `evidence/fixlist-100-L.md`): 39, 49, 54, 60, 61, then a run past onboarding for 40 (den marker in carry step), 41 (Glow passes 400 uncollected), 52 toast (walk into a wisp). Brief: `StudioMemoryProfiles = true` before Play; instance paths; ≤40 calls; 3–5 rows per run (split into L and M if needed).
3. Re-tests F02, F24, F15 and first-timer 23, then the final stage (all `tests/SCENARIOS.md` in batches incl. folded checks: row 42 with the normal camera, row 50 rest, pill no-goal, pill hides on Shop, "Click Raid" hint, Moonlit "x2 Glow"; full review 23; Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413.
- Hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). Event setup: `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"`.
- Coordinate clicks often miss; `moveTo`/clicks by instance path work. Batch K: ~71 tool calls for 5 rows.
- Getting past onboarding costs most of a run; a test hook to skip onboarding in the memory profile would save budget (ask the scripter if the next batch stalls again).
- Next numbers: review 23, handoff 110, first-timer 23.
