# Handoff 112: producer, overnight cycle (pre-final step 1, batch M)

2026-12-01. Replaces `111-producer.md`. A fresh producer session picks up from here.

## This cycle
- **Playtester batch M1** (`evidence/fixlist-100-M.md`, screenshots `fixlist-100-M-52-*.jpg`): row 52. The "+1 Moon Shards" toast showed on both pickups (PASS). Wisps read from about 40 studs as a violet orb with a halo and a beam (PASS). Near-spawn FAIL: the 6 `WispSpawn` parts sit on a radius-15 ring around the origin. None were alive at about 15 s and 5 at about 35 s, all 116–145 studs from the player.
- **Playtester batch M2** (same file, "## Batch M2", screenshots `fixlist-100-M-40-*.jpg`, `-41-*.jpg`): row 41 PASS on a fresh profile (680 waiting, hint "Your Glow is ready. Tap Collect again!"). Row 40 NOT RUN for the toward-den case: `character_navigation` ignores speed and delivers in one call, so the retry needs keyboard walking. The facing-away case was fine. Fresh spawn HRP (-102, 4, -82); tutorial den (-102, 0.7, -22).
- Output in both runs: only the 3 known `rbxassetid://203785492` warnings. Play stopped, `StudioMemoryProfiles = true` left on. M2 reports that raw x/y mouse clicks did not register at all this run, while `instance_path` clicks worked.
- Fixlist 41 ticked; 40 and 52 annotated. The Haunted Moon Buy-fold note is closed (batch L "More" cue). One decision logged in `DECISIONS.md` (extra wisp spots near spawn).
- Four checks: Lune 854/0, selene clean (no src change this cycle).

## Features
Unchanged: F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 pass. F02, F24 and F15 stay blocked until the last rows are seen and re-tested. F06 and F07 are blocked on the owner's two-client session. F18 is blocked on the owner's Kenney import, then rows 40–42.

## Open rows
40 (toward-den marker under SHOP pill, keyboard walking), 52(c) (wisp near spawn, code fix below), 42 (den ground with the normal camera, final run), 49 control shot (final run), 50 rest (final run).

## Next step (exact)
1. **Scripter**: row 52(c). Add 2–3 wisp spots to the pure `Plots.wispSpots()` layout (`src/Shared/Plots.luau` or wherever `Plots.Layout.wisp*` lives; built by `src/Server/Services/DenWorldService.luau`), on the walk between the fresh spawn (-102, 4, -82) / tutorial den (-102, 0.7, -22) and the plaza, so a wisp is reachable within the first minute. Keep the `WispSpawn` tag; update the Lune spec for `wispSpots`; if a Config key changes, update `docs/contracts.md`. Done = four checks clean, `handoff/113-scripter.md`. Read `design/ARCH.md` lines ~560–590 and `docs/contracts.md` ~733.
2. **Playtester batch N** (`evidence/fixlist-100-N.md`): 52(c) re-check (wisp within reach of spawn in the first minute, event on), and row 40 with keyboard walking toward the den on a fresh profile (≤45 calls; if the tutorial eats the budget, split into two runs).
3. Then re-test F02, F24 and F15, run first-timer 23, and move to the final stage (handoff 111 lists the folded checks; full review 23; Gate C).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413. Prefer `instance_path` clicks; raw x/y clicks are unreliable.
- Hooks: `ServerStorage.RebirthTestHook` ("seed"); `ServerStorage.EventTestHook` ("grant", userId, n). Event setup: `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"`.
- Next numbers: handoff 113, review 23, first-timer 23, evidence batch N.
