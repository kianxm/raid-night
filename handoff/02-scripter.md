# 02 scripter: F16 fix review 01 (block list vs revenge, pass ownership retry)

## What changed
1. Revenge ignores the original raider's block list. The revenger's own list still refuses.
   - Async: `RaidRules.canStartAsync` refuses on `theyBlock` only when `revengeRaidId == nil`.
   - Live: `MatchmakingService.check()` no longer reads the target's list (also drops one yield);
     the block set comes from new pure `Matchmaking.revengeBlockSet(target, revengerBlocksTarget)`.
   - Portal: revenge rows were also dropped by the target's snapshot list in `GetRaidTargets`;
     now skipped for `pick.isRevenge`. Normal rows unchanged.
   - Token spent-once and the pair limit are untouched.
2. Pass ownership retry. `UserOwnsGamePassAsync` that ERRORS now counts as not owned and is retried
   on `Config.Purchases.passCheckBackoffSeconds = { 2, 5, 15, 45, 120, 300 }` (new key, via
   `Economy.passCheckDelay(retry)`), then repeating the last interval (300 s) for as long as the player is in the game (fix round 1). A clean
   "not owned" answer is final. A later success calls `setOwned` (perks on).
   One thread per pass (`checkPass`).
3. Block list cap: left at `maxBlockedUserIds = 200`. The playbook (note 33) has no block-list
   guidance. Roblox's own limit is large, so a lower cap would refuse honest reports. With this fix
   a listed strong raider can still dodge normal raids but no longer cancels a revenge. Producer to record.

## Files
src/Shared/RaidRules.luau, src/Shared/Matchmaking.luau, src/Shared/Economy.luau, src/Shared/Config.luau,
src/Server/Services/MatchmakingService.luau, src/Server/Services/PurchaseService.luau,
docs/contracts.md (revenge/block rules, pass ownership, Config row), specs:
tests/specs/AsyncRaidRules, Matchmaking, Purchases, PurchaseSource (.spec.luau).
Specs cover: async and live revenge succeed when the target blocks the revenger; the revenger's own
list refuses; normal raid refused by either list; spent/missing token refused; pair limit; backoff
schedule (shape, ends); source guard that `checkPass` loops on the player being present and uses the delay.

## Verify
- `lune run tests/run.luau` (653 pass), `stylua src tests tools`, `selene src`, `luau-analyze ...` all clean.
- One Play: server started with no errors.
- Studio, block vs revenge: `RaidTestHook`/`DataTestHook` `hook:Invoke("block", "raider")` (existing) makes
  the test raider list the defender; with a revenge token against the test target the portal row and
  StartRaid / live join must still work. `"block", "defender"` (revenger blocks target) must refuse.
- Studio, pass failure: ids are 0, so use the Studio-only hook on the server (execute_luau, Server):
  `game.ServerScriptService:SetAttribute("PassCheckFailures", 2)` then
  `game.ServerScriptService:SetAttribute("PassCheckStudioOwn", "vip")` BEFORE a player joins (or restart play).
  Expect `ownsPass(userId,"vip")` false for ~2 s and ~5 s, then true at about 7 s (the third check
  succeeds).
- Studio, retries past the schedule (fix round 1): there is no "stays off this session" warning any
  more. With `PassCheckFailures = 7` (more than the 6 scheduled retries) set before join, expect no
  warn, `ownsPass` false through the 2, 5, 15, 45, 120, 300 s retries, then the seventh check (about 487 s in) still fails and the next one,
  300 s later (about 787 s in), succeeds and turns "vip" on. To see it fast, also set
  `game.ServerScriptService:SetAttribute("PassCheckRetrySeconds", 3)`: every retry then waits 3 s, so
  with `PassCheckFailures = 7` "vip" turns on about 21 s after join, and with a large value
  (e.g. 1000) retries just keep going every 3 s, with no warn and no extra threads, until the player
  leaves (then they stop). Both attributes are read only when `RunService:IsStudio()`.

## Open questions
- `assets/LEDGER.md` shows as modified in git; not mine, left alone.
- `Purchases.passes` ids are all 0, so no real check runs until passes are created.
