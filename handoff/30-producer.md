# Handoff 30 — producer, overnight cycle (F09)

2026-12-01. Supersedes `25-producer.md`. (26 and 29 are this cycle's ui-builder handoffs; 27 and 28 are the scripter's.) A fresh producer session resumes from here.

## This cycle
F09 (Raid log and revenge) **passes**. The playtester flipped it in run D, and it held in run E.
- **Run A** (`evidence/F09-A.md`): revenge through the shield at 27.5%, token spent, second use refused `RevengeExpired`, pair limit `PairLimit`. Not seen on login, because Memory profiles don't persist across Play.
- **UI round 1** (96807e4, `handoff/26-ui.md`):
  - dead "Revenge taken"/"Expired" pill;
  - plain refusal toasts;
  - "New" pill on rows.
- **Run B** (`F09-B.md`, DataStore mode on the test place): login race found. GetRaidLog ran before the profile loaded, got an empty list, and marked the log seen.
- **Fix round 2** (909cfc6, `handoff/27-scripter.md`): `GetRaidLog(markSeen)` returns nil until the profile loads; the client retries.
- **Run C** (`F09-C.md`): badge, auto-opened panel and New pill on login; relog clears them.
- **Run D** (`F09-D.md`): revenge half passes; flipped.
- **Review 09** (`review/09.md`): 8/10. Should-fix 1: a token could pay twice while the first escape was InFlight. Fixed in server 06f6f52 (`handoff/28-scripter.md`: Open_ index + settling set, spec, `Locked` before the private checks) and ui 87a8ce0 (`handoff/29-ui.md`):
  - the row closes only on escape;
  - the row line "Free · past their shield · +10% Glow";
  - the pill fits;
  - one shared fetch.
- **Run E** (`F09-E.md`): the regression holds. The InFlight case was not driven in Studio; the Lune spec covers it. **Addendum**: 9/10, 0 blockers, 4 new nits for the pre-final scripter pass.
- **First-timer 09**: the leftovers go to F15.
- Lune 713 green. The four commands were clean at 06f6f52 and 87a8ce0; nothing in `src/` changed after that.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08, F09 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F10 → F15, F17 → F23 | not started; F10–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- "Sees on login" means the badge plus the New pill. The test-id name "Raider" is accepted.
- `GetRaidLog(markSeen)`.
- The revenge double-payout fix.
- F09 passes on one server; the addendum nits go to the pre-final pass.
- The revenge row line; the first-timer 09 leftovers go to F15.

## Next step (exact)
**F10 Gear in raids** through `build-feature`. Its state is `"state": "built"`, so start at step 5.

done_when: "Grapple, smoke bomb, decoy, speed coil and lockpick each work in a live raid, are validated on the server, respect their cooldowns, and can be turned off by their switch; a client firing a gear remote with bad arguments or without owning the gear is refused." Scenario 17 (`tests/SCENARIOS.md` line 27).

**First, a decision.** The lockpick rule (BOARD "The producer decides"): keep "picks one lockdown after 8 seconds", or switch it off in `Config.Gear`. Ask the `designer` with playbook note 21/22 (whichever covers raid tools/fairness), record the answer in DECISIONS, and keep it a Config value.

**Then the `playtester`, run A**, at 801×413:
- Use the stand-in den from F06 (`evidence/F06-standin.md`) for a live raid on one client.
- Use each of the 5 gear items: effect, cooldown refusal, switch off → refused.
- Unowned gear → refused; bad args → refused.
- Spread out rapid calls (rate limiter, see the F16 note on the board).

What needs a second client: a decoy/smoke seen by the defender, or the lockpick against a live owner's lockdown. Record those as "not run", and decide as with F08/F09 whether one-server evidence suffices. If the decoy's effect only exists for the other player, F10 may need to go Blocked like F06.

**After that:** the `first-timer` if the gear UI is new-player-visible, then the `reviewer` (gear remotes, ownership, cooldowns): review 10.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, then start.
- Async raids in a playtest: set the ServerStorage attribute `StudioAsyncRaids` = true (Studio only). Never edit `Config.Flags`.
- F09 seeding: the raider needs `denLevel` ≥ 5 and the user's `createdAt` aged, or StartRaid answers `NewPlayerProtection`.
- Memory profiles don't persist across Play. For a login check, use the test place's DataStore (`StudioMemoryProfiles` false), then set it back to true.
- `require(EscrowService)` from `execute_luau` gets a separate module copy. Testers use a temporary edit-mode `ZZ_Driver` Script (never in `src/`) with a BindableFunction, and delete it after.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged. Keyboard holds (F) may not register; testers fire the prompt client-side.
- Playtesters hit the 50-turn limit at about 5 steps with seeding. Split the login and action halves into separate runs. Resume a stopped agent with SendMessage asking it to finish the evidence.
- The reviewer has no Write tool: save its reply as `review/NN.md`. Next review number: 10. Next handoff number: 31.
- Check that any new spec from a scripter is registered in `tests/run.luau`'s SPECS list.
