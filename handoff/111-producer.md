# Handoff 111: producer, overnight cycle (pre-final step 1, ui round 110 + batch L)

2026-12-01. Replaces `109-producer.md`. A fresh producer session picks up from here.

## This cycle
- **ui-builder round** (`handoff/110-ui.md`, commit 86c2e58): 39 billboard `MaxDistance` 22→60 in `ShopController.luau` (camera-measured); 49 `CritterLabelController.luau` overlap check now uses `Adornee or Parent` and blocks the stall box and badge; 54 `Strings.luau` eventEggNote "a chance of a special look", `{tier}` removed (and from `EventController.luau`); 60 `RebirthController.luau` legend line dropped; 61 `Theme.closeX` 44→52 px, `hatchLookGlow` uses "×". Found: the Studio mouse tool's coordinate clicks land ~x-47, y+58 off target, which likely explains the "clicks did not land" reports in batches I–K. Four checks clean (Lune 854/0).
- **Playtester batch L** (`evidence/fixlist-100-L.md`, screenshots `fixlist-100-L-*.jpg`): 39, 49 (no control run), 54, 60, 61 PASS; 52 NOT RUN. Output: only the three known `rbxassetid://203785492` warnings. Play stopped, event switches cleared, `StudioMemoryProfiles = true` left on.
- Fixlist rows 39, 49, 54, 60, 61 ticked in `design/F15-fixlist.md`. One decision logged in `DECISIONS.md`.
- Both agents hit the 50-turn limit once and needed a resume; keep briefs to 3–5 rows.

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24, F15 blocked until the last rows are seen and re-tests run. F06, F07 blocked (owner's two-client session). F18 blocked (owner's Kenney import, then rows 40–42).

## Open rows
40 (den marker in the tutorial carry step), 41 (Glow passes 400 uncollected, hint not stale), 52 toast ("+N Moon Shards" on walking into a wisp), 42 (den ground with the normal camera, fold into final run), Haunted Moon panel Buy below the fold (noted in 110-ui, check in batch M), 49 control shot (final run).

## Next step (exact)
1. **Playtester batch M** (evidence `evidence/fixlist-100-M.md`): rows 40, 41, 52 toast, and whether the Haunted Moon panel's Buy is reachable (scroll cue). All need a run past onboarding: if getting through onboarding again eats the budget, first ask the **scripter** for a Studio-only onboarding-skip hook (e.g. `ServerStorage.OnboardingTestHook`, only when `RunService:IsStudio()` and `StudioMemoryProfiles`), done = four checks clean, `handoff/112-scripter.md`. Playtester brief: `StudioMemoryProfiles = true`, 801×413, click offset ~x-47, y+58, ≤45 calls.
2. Then re-tests F02, F24, F15 and first-timer 23, then the final stage (all `tests/SCENARIOS.md` in batches incl. folded checks: row 42 normal camera, row 49 control, row 50 rest, pill no-goal, pill hides on Shop, "Click Raid" hint, Moonlit "x2 Glow"; full review 23 reading FlagService, EventService, PurchaseService, MatchmakingService, NotificationService; Gate C report).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413.
- Hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). Event setup: `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"`.
- Next numbers: handoff 112, review 23, first-timer 23, evidence batch M.
