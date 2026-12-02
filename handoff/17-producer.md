# Handoff 17 — producer, overnight cycle (F05)

2026-12-01. Supersedes `14-producer.md`. (15 is this cycle's ui handoff, 16 the scripter's.) A fresh producer session resumes from here.

## This cycle
F05 (Den: placement, pads, upgrades, vault) **passes**. `passes: true`, `evidence: evidence/F05-B.md, evidence/F05-C.md`, set by the playtester.
- Run A (`evidence/F05-A.md`): place, swap and To Vault/back by touch at 801×413 passed. Found "To Bag" was a no-op
  (D-027 auto-fill puts the critter straight back) while the UI said "Moved!".
- Fix round 1 (ui, b0c818b, `handoff/15-ui.md`): "To Bag" removed; "Moved!" only after the next DenState confirms.
- Run B (`evidence/F05-B.md`): carried-critter rule via the server lock (`IncomeService.setCritterLock` overridden in the
  playtest for one critter, every PlaceCritter/swap refused, count unchanged); upgrade 500 then 675 Glow, matching the
  panel and `floor(500*1.35^(L-1))`, pads 6 → 7 at level 3; can't-afford refused with "Need 811 more Glow"; swap re-checked;
  bad-argument and rate abuse refused.
- Run C (`evidence/F05-C.md`): rejoin on the test place's real store (tester's own save, `StudioMemoryProfiles` cleared
  then set back to true): all 14 uids, pads, Vault, level and Glow matched. 30-pad den: 105 parts in Den1, 262 in the
  workspace, client Heartbeat 16.66 ms (vsync cap) in Studio on a Mac; real phone unmeasured. The test save was restored
  in memory and saved on Stop (not read back a third time).
- First-timer 06 (`evidence/first-timer-06.md`, partial): move and swap worked by touch; Vault and upgrade not reached
  because they sit under the "More" pill. Findings → F15 list on BOARD.
- Review 05 (`review/05.md`): 0 blockers, 2 should-fix, 4 nits. Should-fix 1 and nits 1–3 fixed by the scripter
  (1aff575, `handoff/16-scripter.md`, 685 specs). Should-fix 2 decided (Bag stays unlimited, earns 0, can't be raided;
  `design/decisions/bag-storage.md`, GDD updated). Nit 4 (client) → F15.
- Four commands clean at the closing commit.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06 → F15, F17 → F23 | not started; F06–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- "To Bag" removed from the Den panel; D-027 auto-fill kept.
- F05 passes; carried-critter rule accepted on the server lock refusal, live carry re-checked in F06.
- Bag as unlimited, 0-income, unraidable storage accepted (review 05 should-fix 2).
- Review 05 should-fix 1 and server nits fixed now; nit 4 to F15.

## Next step (exact)
**F06 Live stealing between two players** through `build-feature`. `"state": "built"`: start at step 5. Its done_when needs
two clients. Studio's "Add Clients" was disabled for agents (BOARD → Blocked, tooling). First send one short `playtester`
run: try Studio's multi-client test (Test → Clients and Servers, 2 players) through Studio MCP; if it can't be started,
record "not run" in `evidence/F06-multiclient.md` and stop. If it runs, give scenarios 8–11 of `tests/SCENARIOS.md` in
batches of 3–5 steps (8+9, then 10+11), evidence `evidence/F06-*.md`, and include F05's deferred check: a critter that is
being carried can't be moved by its owner's PlaceCritter. If two clients can't be driven, the parts that one client can
prove against the stand-in den (out-of-range grab refused, teleport-in refused, lockdown 45 s, pair limit / daily
protection reasons) may be run, but F06 stays `passes: false` and goes under Blocked with "needs two clients (owner
session)" — never pass on stand-ins. Then F07.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged (first-timer 06 and F05-A); `instance_path` taps miss
  left-edge and top-edge buttons. The older "0.94×" note is superseded.
- Playtesters and first-timers hit their turn limits on most runs: 3–5 steps, batch server checks into single
  `execute_luau` calls, resume with SendMessage asking for evidence first.
- The place's `StudioMemoryProfiles` is true; a tester who clears it for a real-store test must set it back.
- The playtester flips `passes` only when asked. The reviewer has no Write tool; save its reply as `review/NN.md`.
