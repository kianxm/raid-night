# Handoff 25 — producer, overnight cycle (F08)

2026-12-01. Supersedes `21-producer.md`. (22, 23 are this cycle's scripter handoffs, 24 the ui-builder's.) A fresh producer
session resumes from here.

## This cycle
F08 (Async raids on offline dens) **passes** (flipped by the playtester in run D, kept in run E).
- Run A (`evidence/F08-A.md`): the Studio switch `StudioAsyncRaids` was honoured only by escrow. Fix round 1 (07d1e82):
  `src/Server/StudioFlags.luau`, one Studio-gated switch for every async gate (`handoff/22-scripter.md`).
- Run B (`F08-B.md`): scenario 13 passes. Run C (`F08-C.md`): scenario 14 passes (pair limit seeded to 2).
- Review 08 (`review/08.md`): 7/10, blocker = 4 h shield held only in the raiding server. First-timer 07: no visible Grab
  prompt in a pocket raid, hint pill over the timer, jargon. Fix round 2: server 691b13c (shield at the debit + in RaidLocks,
  lockTtl 360 + refresh, power band re-check, presence fails closed, pocket `StealPrompt`), ui ba08e79 (raid HUD, goal line,
  critter pointer, drawn arrow, plain-words portal/result; `handoff/24-ui.md`), server part 2 3387063 (StartRaid returns
  a public refusal reason). Run D (`F08-D.md`): 13 and 14 pass. First-timer 08: a new player can raid without help.
- Re-review 8/10 (N1 revenge release dropped the lock shield; N2 refusal order leaked presence/block). Fixed in 2308d44
  (`handoff/23-scripter.md` Part 3). Addendum 9/10, 0 blockers. Run E (`F08-E.md`) smoke passes. Lune 711 green.
- Four commands clean at the closing commit.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session (scenarios 8–11, F05's live carry check, cross-server EscrowCredit) |
| F09 → F15, F17 → F23 | not started; F09–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
Studio switch helper; shield fix (debit guarantee, RaidLocks, lockTtl 360); empty escape still reports a 4 h shield; public
refusal reasons with private checks last; F08 passes on one server with cross-server items deferred; review 08 addendum
new 1–2 and nits 5–7 to the pre-final scripter pass; first-timer 08 wording to F15. All also on `BOARD.md`.

## Next step (exact)
**F09 Raid log and revenge** through `build-feature`. `"state": "built"`: start at step 5.
done_when: A raided player sees the raider and the lost critter in the raid log on login; one tap starts a revenge raid
that ignores the shield once and pays +10% loot; the revenge token is spent exactly once; the pair limit still applies.
Scenario 15 (`tests/SCENARIOS.md` line 25).
Plan: `playtester` run A at 801×413: seed a test player (id <= -1000000, or the Studio user's save) that was raided offline by
a seeded raider (a real async raid from F08's recipe, `evidence/F08-E.md`, gives a genuine log entry), log in, check the log
names raider + critter (screenshot), one tap → revenge raid (async if raider offline: needs `StudioAsyncRaids`), shield
ignored once, Glow ≈ 27.5% of stored, token spent; a second revenge on the same token refused (`RevengeExpired` or similar);
pair limit still applies. Then `first-timer` (the raid log is new-player-visible), then `reviewer` (revenge token, Glow,
remotes): ask scout for the raid-log/revenge files (`RaidLogService`? `RevengeController`, `RaidRules` revenge parts).
Live revenge between two online players is two-client: record "not run" if needed.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- Async raids in a playtest: ServerStorage attribute `StudioAsyncRaids` = true (Studio only). Never edit `Config.Flags`.
- `MatchmakingTestHook "seed"` always adds a power-1000 den with a revenge token; `AsyncRaidTestHook start <id> [revengeRaidId]`.
- `require(EscrowService)` from `execute_luau` gets a separate module copy. Testers use a temporary edit-mode Script
  (e.g. `ZZ_Driver`, never in `src/`) exposing a BindableFunction; delete it after.
- A test defender can be protected by loss rules after a steal; use a fresh id per transfer.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged.
- Playtesters and first-timers hit turn limits: 3–5 steps, batch server checks; resume a stopped agent with SendMessage
  asking it to finish the evidence file.
- `StudioMemoryProfiles` is true; a tester who clears it must set it back.
- The playtester flips `passes` only when every mapped scenario ran and passed. The reviewer has no Write tool; save its
  reply as `review/NN.md`. Next review number: 09.
- Check a scripter's new spec is registered in `tests/run.luau`'s SPECS list.
