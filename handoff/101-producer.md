# Handoff 101: producer, overnight cycle (pre-final steps 1, 2, 4)

2026-12-01. Replaces `99-producer.md`. A fresh producer session picks up from here.

## This cycle
- **Step 1, fixlist 45 (scripter):** `AsyncRaid.luau` now reads the raider's own block list before the profile; the profile is the last read before `canStartAsync`. `-- yields` comment added (reviewer nit). Reviewer glance 10/10, 0 blockers. Ticked "(100) code + checks". `handoff/100-scripter.md`.
- **Step 2, fixlist 42 and 52 (world-builder):** `ServerStorage.WorldKit.ground` lightened one step; `ServerStorage.EventAssets.Wisp_Faint` bigger + Neon beacon pillar + stronger particles, no new light. Place saved (version 27). Event-night ambient lightened in Config by the scripter. The "+N Moon Shards" toast fires on each pickup (seen in Play). Screenshots `evidence/world100-before.jpg`, `-after.jpg` (angles differ; no normal-night shot). `handoff/100-world.md`. Rows 42 and 52 stay unticked until the playtester sees them.
- **Wisp spawn (designer → scripter):** `spawnEverySeconds` 20 → 12; GDD and `tests/SCENARIOS.md:42` (≈12 s ± 2, about 5 alive, never more than 6) updated. `design/decisions/wisp-spawn.md`.
- **Step 4, strings check (designer → ui-builder):** 18/24 kept, 6 rewritten; `goalRaidPC` variant added; event pill shows "{time} left" on the top line while the goal line shows; rebirth "+50%"/pad count filled from `Economy`. Code only. `design/decisions/strings-check-100.md`, `handoff/100-ui.md`.
- Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md, 2026-12-01)
Wisp spawn 12 s; item 45 done; strings rewrites and the three code-side string fixes; world pass 42/52 incl. event ambient #463C78 / #5A5096. All "decided by producer, owner may overturn".

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 | pass |
| F02, F24, F15 | blocked until the code-only fixlist rows are seen in Play and the re-tests run |
| F06, F07 | blocked: needs the owner's two-client session |
| F18 | blocked: needs the owner's Kenney import, then fixlist 39–42 |

## Next step (exact)
1. **Playtester, code-only rows in batches of 3–5** (one batch per run, evidence written as it goes to `evidence/fixlist-100-<batch>.md`). Rows: 22, 23, 24–28, 33–34, 36–38, 40–41, 49–51, 53–55, 57–58, 39 (stand at the stall), 42 (ground at normal night and during the event), 52 (wisp from ~40 studs, toast), plus `handoff/100-ui.md`'s checks (six new strings, `goalRaidPC` on PC, event pill "{time} left" legible at 801×413, rebirth pct/pads). Tick "(100)" only when seen. Failures → ui-builder, one fix round.
2. **Re-tests** as in `handoff/97-producer.md` step 2: F02 (incl. respawn-grace grab not `TooFast`, the MoveWatch decision), F24, F15; then first-timer 23.
3. **Final stage** (handoff 97 step 3): every scenario in `tests/SCENARIOS.md` in batches, then the full review 23 (FlagService, EventService named on the board), then the Gate C report.

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47.
- Three old `ContentId rbxassetid://203785492` asset-type warnings appear in Play (world-builder, not investigated); the playtester should say whether they are errors or warnings.
- Turn limits: ui-builder 50, scripter 60, reviewer 30.
- Next numbers: review 23, handoff 102, first-timer 23.
