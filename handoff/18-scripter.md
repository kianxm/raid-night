# 18 scripter: F06 fix round 1 (teleport-in grab refused)

## Change
A raider whose movement was impossible on foot just before a grab is refused with `TooFast`.
- New pure module `src/Shared/MoveWatch.luau`: per-player movement budget, same idea as the carry budget. It refills at `approachMaxSpeed`, holds `approachMaxSpeed x approachLagSeconds + approachSlackStuds` studs, and each sample pays the X/Z distance moved. An overdraw is a jump and blocks grabs until `now + approachBlockSeconds`.
- `RaidRules.Reason.TooFast` added; `canGrabLive` takes optional `recentJump` and refuses `TooFast` after the `OutOfRange` check (so out of range still reads OutOfRange).
- `RaidService`: samples every player's root part at 10 Hz (in the carry tick) and once more at the start of `requestGrab`, so a teleport right before the grab counts. A new root part (respawn) starts a fresh watch; the Lockdown push-out calls `MoveWatch.shift` so the server's push is not charged to the player.
- The watch is checked at the grab start and on every hold tick (`stepHolds` runs `checkGrab`), so a jump mid-hold cancels the hold. Only live dens (not tutorial or async).

## Thresholds (Config.LiveRaid)
approachMaxSpeed 32 studs/s, approachLagSeconds 1, approachSlackStuds 6 (so a bank of 38 studs), approachBlockSeconds 3.

## Files
src/Shared/MoveWatch.luau, src/Shared/RaidRules.luau, src/Shared/Config.luau, src/Server/Services/RaidService.luau, tests/specs/MoveWatch.spec.luau, docs/contracts.md. No client change: no client text is mapped for live grab reasons.

## Verify (single-client Play, StudioMemoryProfiles, stand-in den as in evidence/F06-standin.md)
1. Teleport the character from far away (over 40 studs, e.g. 75) to about 5 studs from a stand-in pad, then at once `hook:Invoke("grab", plot, pad)`: expect `false TooFast`, log `grab refused ... TooFast`.
2. Wait 3 s without moving and grab again: `true`.
3. Walk (Humanoid:MoveTo) from 30 studs away to the pad and grab: `true`.
Lune: `lune run tests/run.luau MoveWatch`. All suites: 685 passed, 0 failed.

## Open questions
- (Resolved in 1b/2) Server-made moves (grapple, pocket entry and exit, plot assignment) are not charged to the player.
- The Studio run was not done by me; the four commands are clean.

## Round 1b: server-made moves are not teleports
- `tests/run.luau` now lists MoveWatch (10 specs, all pass; total 695).
- `MoveWatch.rebase` moves the watch with no charge. `RaidService.serverMoved(player)` calls it for the player's current root; it is injected into Gear and AsyncRaid as `api.serverMoved`.
- Call sites: Gear grapple PivotTo; AsyncRaid sendHome (pocket exit), trap send-back inside the pocket, pocket entry, test-hook gate teleport; DenWorldService plot assignment via the existing `onPlotAssigned` callback in RaidService. A new character (respawn, spawn into den) gets a 2 s grace (`SPAWN_GRACE` in RaidService) during which the watch only rebases.
- Specs added: "server shift then immediate grab allowed", "client teleport of same distance refused".
- Verify: use the grapple (hook `use grapple`), then grab within 3 s: allowed. Teleport the same distance by script: `TooFast`.

## Round 2 (review 06)
- Blocker 1: a new watch (respawn) is `MoveWatch.block`ed for `Config.LiveRaid.spawnGraceSeconds` (2, moved from RaidService), so no grab inside the grace.
- Blocker 2: `RaidService.serverMove(player, move)` samples first (charging the client's leg), runs the move, then `MoveWatch.shift`s by the server's own delta. Gear grapple and all four AsyncRaid PivotTo sites use it (`api.serverMove` replaces `api.serverMoved`). Plot assignment still uses `serverMoved` (rebase after the fact; the move had already happened in DenWorldService).
- Specs added: teleport then grapple then grab refused; grapple then grab allowed without a teleport; grab inside the spawn grace refused. contracts.md updated.
- Playtester, one client, stand-in den: (1) Blocker 1: set Humanoid.Health = 0, and as soon as the new character exists teleport it from the client side (or server script) next to a pad and call the hook grab within 2 s: `false TooFast`; after 2 s plus 3 s it works. (2) Blocker 2: teleport the character 60+ studs to a spot with line of sight to a pad, then immediately `use grapple` and grab: `false TooFast`. Control: from a standing walk, `use grapple` then grab within range: `true`.

## Round 3 (re-review of round 2)
- Blocker 1: no free rebase of the client's position any more. DenWorldService calls `RaidService.characterPlaced` right after it places a new character at the den spawn (`DenWorldService.onCharacterPlaced`); that anchors a fresh watch at the spawn, blocked for `spawnGraceSeconds`. Every later sample is stepped (charged), so a move inside the grace blocks grabs for `approachBlockSeconds` after the move.
- MatchmakingService revenge arrival PivotTo now goes through `serverMove` (injected with `MatchmakingService.setServerMove`, no require cycle).
- Spec added: teleport during the grace, then grab after it is refused; the respawn spec now asserts what the server relies on (blocked in grace, honest step fits). contracts.md fixed.
- Playtester, one client: set Humanoid.Health = 0; once the new character is at the den, teleport it (server script, `PivotTo`) next to an enemy pad within 2 s; wait 2.5 s; grab with the hook: `false TooFast` (the move is charged). Wait 3 s after the move: grab works. Control: respawn and just wait 2.5 s near the spawn: grab of a pad in range works.
