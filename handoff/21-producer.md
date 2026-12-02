# Handoff 21 — producer, overnight cycle (F07)

2026-12-01. Supersedes `19-producer.md`. (20 is this cycle's scripter handoff, F07 fix round 1.) A fresh producer session resumes from here.

## This cycle
F07 (Escrow: transfers happen exactly once) is **blocked** on two clients. `passes: false`.
- Lune: 702 passed (EscrowSimulation green).
- Scenario 12 passes in full: 5 forced stops mid-transfer on the test place's real store (StudioMemoryProfiles false,
  test ids -1000701..-1000706), 0 duplicates / 0 losses, every record Committed: `evidence/F07-A.md` (savedDefender,
  savedRecordDebited), `evidence/F07-B.md` (savedRaider, debitedUnsaved, savedRecordDebited with a best-effort double crash).
- Scenario 11 (leave mid-carry) is also mapped to F07. `evidence/F07-C.md`: a live grab takes only a lock + carry; escrow
  starts when the carrier reaches home. Raider-leaves (server Kick) passes on the stand-in den; owner-leaves was only a
  `releaseTestProfile` stand-in (not the PlayerRemoving path). The playtester declined to flip `passes` while scenario 11's
  owner half is unrun; not overridden.
- `review/07.md`: 7/10 with a critter-loss blocker (a Live debit saved while Pending stayed open forever if the defender
  never came back) + should-fix 2 (no wake-up to the raider's server). Fixed in round 1 (commit 8960b72,
  `handoff/20-scripter.md`): `Store.readAbsentDebit` (no-lock, no-write read via `updateOffline` write=false), `needFor`
  routes to the raider, `EscrowCredit` wake-up message. `evidence/F07-D.md`: live (3b) and async (3a) recovery with only
  the raider loaded both Committed, 0 dupes/losses. Addendum: 9/10, 0 blockers, 3 nits.
- Four commands clean at the closing commit.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session (scenarios 8–11, F05's live carry check, cross-server EscrowCredit) |
| F08 → F15, F17 → F23 | not started; F08–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- F07 blocked on scenario 11's two-client half; stand-ins not counted.
- Review 07 blocker + should-fix 2 fixed now (round 1).
- Review 07 addendum nits 1, 3 and review 07 nits 4–6 go to the pre-final-review scripter pass (BOARD).

## Next step (exact)
**F08 Async raids on offline dens** through `build-feature`. `"state": "built"`: start at step 5.
done_when: with asyncRaids on in the test game: the portal offers offline dens of similar power, the raid runs in a pocket
den with no teleport, escaping moves one critter and 25% of stored Glow through escrow, the defender gets a 4-hour shield,
and vault critters, shielded dens, new players and blocked players are never offered. Scenarios 13 and 14.
Flip `asyncRaids` only inside a playtest (ServerStorage `StudioAsyncRaids` true; never in committed `Config.Flags`).
Plan: `playtester` run A = scenario 13 (seed 2–3 offline test dens with DataTestHook "seed", ids ≤ -1000000, real store
recipe from `evidence/F07-B.md`; one with a vault critter), single client walks the portal, raids, escapes; check escrow
record, critter + 25% Glow moved, shield 4 h, vault untouched; phone-size screenshot of the portal list. Run B = scenario
14 (shielded, new player, blocked, same player a third time). Then `first-timer` (the portal is new-player-visible), then
`reviewer` (moves saved data): `src/Server/Services/RaidService.luau` async parts, the async matchmaking/portal service
(ask scout for the file), `EscrowService.transferAsync`, specs.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- `require(EscrowService)` from `execute_luau` gets a separate module copy ("escrow storage not ready"). Testers use a
  temporary edit-mode Script (e.g. `ZZ_EscrowDriver`, never in `src/`) that requires it in the real server VM and exposes
  a BindableFunction; delete it after. Test sessions: StudioTestSessions=true + `ServerStorage.DataTestHook:Invoke("load"|"seed"|"show", id)`.
- A test defender can be live-protected by the loss rules (D-031) after a steal; use a fresh id per transfer.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged.
- Playtesters hit turn limits: 3–5 steps, batch server checks into single `execute_luau` calls.
- The place's `StudioMemoryProfiles` is true; a tester who clears it must set it back.
- The playtester flips `passes` only when every scenario mapped to the feature ran and passed. The reviewer has no Write
  tool; save its reply as `review/NN.md`. Next review number: 08.
- Check a scripter's new spec is registered in `tests/run.luau`'s SPECS list.
