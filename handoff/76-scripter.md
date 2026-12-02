# Handoff 76 - scripter (F19 server part)

## What changed
- `Matchmaking.ownBlockList(session, snapshot)` (pure): session list wins (even empty); else the snapshot's `blockedUserIds` or `{}` (snapshot `false` or no field); `nil` when the snapshot could not be read.
- `MatchmakingService.computeTargets`: raider's list via `ownBlockList` (snapshot read only when no session report); `nil` returns `{}` (fail closed). `listBlocks` unchanged.
- `AsyncRaid.startRaid`: same read; `nil` passes `{ targetUserId }` so `canStartAsync` refuses `Blocked` in its normal place (public `Unavailable`). No RaidRules/Types/Net/Config edit.
- Studio hook `block "own"`: `SnapshotService.clearBlockedTest` + new `SnapshotService.saveOwnBlockedTest` (Studio + Memory only; the plan's `saveTest` refuses non-test user ids, so a separate helper stores the caller's own snapshot with `-1000101` listed, no listeners).
- `docs/contracts.md`: block-list fallback sentence and a "Reporting (F19)" bullet in the Matchmaking section. The hook list lives in the MatchmakingService header comment (updated); contracts.md has no hook list.

## Files
src/Shared/Matchmaking.luau, src/Server/Services/MatchmakingService.luau, src/Server/Services/SnapshotService.luau, src/Server/Raid/AsyncRaid.luau, docs/contracts.md, tests/specs/Matchmaking.spec.luau, tests/specs/AsyncRaidRules.spec.luau, tests/specs/RaidServiceSource.spec.luau.

## Specs added
ownBlockList (Matchmaking.spec); unknown own list refuses Blocked after public checks (AsyncRaidRules.spec); source guards for ownBlockList in AsyncRaid and computeTargets (RaidServiceSource.spec).

## Checks
Lune 767 passed 0 failed; stylua clean; selene 0/0; luau-analyze 0 errors. Studio play smoke (Rojo running): server started, profile loaded, no errors (only the existing "ContentId 203785492 Asset type does not match" client lines, not from this change). The `block "own"` hook was not run.

## For ui-builder
- The plan puts `ReportMath` in `src/Client/Hud/ReportMath.luau` (client, not Shared), so I did NOT build it or `tests/specs/ReportMath.spec.luau`; both are yours. No Net/Types/Config change; no new remote.

## Open questions
- Plan open question 1 (live steals in a shared server ignore block lists) is unchanged and still for the producer to record.
