# 48 Scripter: F14 fix round 3 (run D)

Files: `src/Server/Services/NotificationService.luau`, `src/Server/Services/AnalyticsService.luau`, `src/Shared/Analytics.luau`, specs `tests/specs/Analytics.spec.luau`, `AnalyticsServiceSource.spec.luau`.

## Root causes
1. Hook: `testHook` ran `playerOf(a)` for every command and refused any id not in the server. Now `loss`, `resetDay`, `reset` accept any numeric id (memory only, Studio only, nothing sent). `optInResult`/`successfulRaid` still need a player. Doc updated. `raiderUserId` still defaults to the first player here.
2. No `raid_portal_opened`: NOT a regression. `onGetRaidTargets` returns `{}` before the track call when `Config.Flags.raids and StudioFlags.asyncRaidsOn()` is false, and `asyncRaidsOn` needs ServerStorage attribute `StudioAsyncRaids = true`. Run D's setup lists only StudioAnalyticsLog and StudioMemoryProfiles (run A noted StudioAsyncRaids "already true"); I found it nil in Studio now. MatchmakingService is unchanged since round 1. Fix for the run: set `StudioAsyncRaids` true. No code change.
3. No `session_end`: round 2's `playerOf` refused a Player whose `Parent ~= Players`. On Stop/shutdown PlayerRemoving can see a nil Parent, so `track(player, "session_end")` was refused as "no Player". Now `Analytics.acceptPlayer(parented, hasSession)`: a Player outside Players is accepted only while its session is open. `sessionEnded` puts the session back for the one `track`, then forgets it, so whichever handler runs first logs once and the second finds nothing; a late event after the leave still cannot reopen a session. (The pre-fix failure was not reproduced on the old code; the cause is from reading it. The fixed code logged one session_end on Stop.) Specs: pure `acceptPlayer` truth table, source guard on `playerOf`.
4. `ServerStorage.AnalyticsTestHook` (BindableFunction, Studio only, reads only): `H:Invoke("state")` returns `dropped N noPlayer N openSessions N`.

## Verify (Studio, play)
Set ServerStorage attributes `StudioAnalyticsLog`, `StudioMemoryProfiles` (and `StudioAsyncRaids` for step 2) true.
1. `N=ServerStorage.NotificationTestHook; N:Invoke("flag","on"); N:Invoke("loss",-1000201,"Critter","r1","Bandit","Mouse")` then again with raid id r2. Expect `[Analytics] notification_sent 1 Category - revenge | Result - Sent | Logged on - Raider for <your id>`, then `Result - Capped | Logged on - Raider`. (Seen.)
2. With StudioAsyncRaids true, fire GetRaidTargets (it is limited to 3 per window): expect `raid_portal_opened` and `funnel RaidFlow 1 Portal`.
3. Stop the playtest: exactly one `[Analytics] session_end` line before `[DataService] releasing`. (Seen, once.)
4. `AnalyticsTestHook:Invoke("state")` after the 45-call GetRaidTargets burst or fast egg buys.

Commands: tests 740 passed, stylua, selene, luau-analyze clean. Studio: AnalyticsService 14372/3613510237, NotificationService 35669/785973437, Analytics 27047/3302932775 match files; attributes cleared; place saved.
