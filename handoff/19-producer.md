# Handoff 19 — producer, overnight cycle (F06)

2026-12-01. Supersedes `17-producer.md`. (18 is this cycle's scripter handoff, rounds 1–3.) A fresh producer session resumes from here.

## This cycle
F06 (Live stealing between two players) is **blocked**: it needs two real clients. `passes: false`.
- Multi-client probe (`evidence/F06-multiclient.md`): no agent route starts two clients (`start_stop_play` has no
  client count; no plugin action; `StudioTestService`/`TestService` have no multi-client API; keyboard input needs a client).
- Single-client checks against the stand-in den (`evidence/F06-standin.md`): out-of-range → `OutOfRange`; lockdown 45 s,
  raiders inside can leave, re-entry pushed out and refused `LockdownActive`; `PostLossSafety` 60 s; `PairLimit` (2);
  `LiveProtected`. Not counted as a pass.
- Gap found: teleporting next to a pad then grabbing was allowed (range-only check). Fixed by the scripter in three rounds
  (`handoff/18-scripter.md`): pure `src/Shared/MoveWatch.luau` (approach budget, `TooFast`, `Config.LiveRaid.approach*`,
  `spawnGraceSeconds`), `RaidService.serverMove` for grapple / AsyncRaid / revenge arrival, the spawn grace anchored at the
  server's spawn via `DenWorldService.onCharacterPlaced`. Commits a1f114b, 1fd8e6b, 07d4dee, 2af5191. 699 specs.
- Studio re-checks `evidence/F06-r1.md`, `F06-r2.md`, `F06-r3.md`: teleport-in, teleport+grapple and reset+teleport all
  refused `TooFast`; walk-up, grapple-then-grab and post-respawn walk-up allowed; no game errors.
- `review/06.md`: 5/10 → 6/10 → 8/10, no blockers left. Should-fix 5 (watch dropped when root briefly missing) and
  nit 7 go to the scripter pass before the final review (BOARD).
- Four commands clean at the closing commit.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06 | blocked; owner's two-client session (scenarios 8–11 + F05's live carried-critter check) |
| F07 → F15, F17 → F23 | not started; F07–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- F06 blocked on two clients; stand-in checks not counted as a pass.
- Live grab after an impossible move refused (`TooFast`); server-made moves don't count.
- Review 06 nit 7 accepted: a 38-stud approach allowance (lag/speed-coil headroom).
- Review 06 blockers fixed now; should-fix 5 deferred to the pre-final-review scripter pass.

## Next step (exact)
**F07 Escrow: transfers happen exactly once** through `build-feature`. `"state": "built"`: start at step 5.
done_when: Lune EscrowSimulation green; in Studio, forcing a stop mid-transfer at least five times leaves zero duplicated
and zero lost critters after recovery, with the server Output saved as evidence (scenario 12 of `tests/SCENARIOS.md`).
First run `lune run tests/run.luau Escrow` yourself. Then one `playtester` run, single client, test ids only
(≤ -1000000), `StudioMemoryProfiles` true: drive an escrow transfer between two test profiles from the server
(no second client needed), stop Play between debit and credit (a hook or a yield in the test, not a src edit),
restart, let recovery run, count critters by uid; 5 stops, in batches of 2–3 per run, evidence `evidence/F07-*.md`
with the server Output pasted. Read `src/Server/Services/EscrowService.luau` / `src/Shared/Escrow.luau` names only via
the playtester. Reviewer after it passes (it touches saved data): `src/Shared/Escrow.luau`, `EscrowService.luau`,
`DataService.luau`, the specs. Then F08.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged.
- Playtesters hit turn limits: 3–5 steps, batch server checks into single `execute_luau` calls, don't require a second
  copy of server modules (it raised a DenWorldService error in F06's stand-in run).
- The place's `StudioMemoryProfiles` is true; a tester who clears it for a real-store test must set it back.
- The playtester flips `passes` only when asked. The reviewer has no Write tool; save its reply as `review/NN.md`.
- Check a scripter's new spec is registered in `tests/run.luau`'s SPECS list (MoveWatch wasn't at first).
