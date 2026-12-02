# F01 fix round 1: Studio hooks for the two unobserved clauses (scripter)

## What changed
Two Studio-only ServerStorage boolean attributes in `DataService`, read only when `RunService:IsStudio()`. Live behaviour is unchanged (no hook is read on a live server).
- `StudioFailNextLoad`: the next player load in `onPlayerAdded` takes the real failure branch (as if `StartSessionAsync` errored), so it warns, kicks with `MESSAGE_LOAD_FAILED` and returns before any session, profile or listener exists. The attribute clears itself after one use.
- `StudioSaveNow`: calls `:Save()` once on every active held session (players and test sessions) and clears itself.

Files: `src/Server/Services/DataService.luau`, `tests/specs/DataServiceFailureHooks.spec.luau` (new, source guard), `tests/specs/TestProfiles.spec.luau` (attribute-read count 2 to 5, comment explains), `docs/contracts.md` (Studio-only list, "Save-failure hooks").

## Lock path (read from ProfileStore.luau, no bug found)
`Save()` runs `SaveProfileAsync`, whose UpdateAsync transform edits data only if `MetaData.ActiveSession` is `{game.PlaceId, game.JobId, ...}` of this server AND `MetaData.SessionLoadCount == profile.load_index`. Otherwise nothing is written. After the call, `session_owns_profile` is false, so it removes the session from autosave and fires `OnSessionEnd`. DataService's `OnSessionEnd` handler then clears `sessions[userId]` and kicks with `MESSAGE_SESSION_LOST` (player sessions); test sessions (no Player) only `warn("test session lock lost ...")` and drop from `testSessions`. The other server's data and ActiveSession are left untouched. No fix needed.

## Playtester recipe
Failed load (use a real Studio player, Play Solo or Local Server):
1. Before the player joins (Edit mode command bar, or at Play start before join): `game.ServerStorage:SetAttribute("StudioFailNextLoad", true)`. With solo Play the player joins at start, so set it in Edit mode first (attributes set in Edit persist into the play session; clear it after).
2. Expected server Output: `[DataService] STUDIO TEST HOOK: StudioFailNextLoad injected a load failure for <userId>`, `[DataService] StartSessionAsync errored for <userId>: injected by StudioFailNextLoad`, `[DataService] could not load profile for <userId>; kicking`. Player is kicked with the "We couldn't load your save..." message. No `[DataService] loaded <userId>` line, and no `releasing` line. The real save is not touched (compare glow/data on the next normal join).
3. The attribute reads `nil` afterwards. A second join loads normally.

Session lock (test key, no real account):
1. Play with `ServerStorage:SetAttribute("StudioTestSessions", true)` set, then Server command bar: `game.ServerStorage.DataTestHook:Invoke("load", -1000001)`. Expect `loaded` and a held session on key `Player_-1000001` in store `PlayerProfiles` (the default Data store, not a mock; DataStore mode only).
2. Simulate a second server (Server datamodel, `DataStoreService:GetDataStore("PlayerProfiles"):UpdateAsync("Player_-1000001", fn)`). In `fn(v)`: set `v.MetaData.ActiveSession = { game.PlaceId, "OTHER-SERVER-JOBID", "other-session" }` (format `{PlaceId, JobId, uniqueSessionId}`; JobId must differ from this server's `game.JobId`, which is "" in Studio). Also set `v.Data.lockProbe = "other server"` as a marker. Return `v`. Keep every other field.
3. `game.ServerStorage:SetAttribute("StudioSaveNow", true)`.
4. Expected Output: `[DataService] STUDIO TEST HOOK: StudioSaveNow saving 1 held session(s)`, then `[DataService] test session lock lost for -1000001`. (For a real player key the line is `session lock lost for <userId>; kicking` and the kick message is "Your save was opened in another server...".)
5. Read the key again with GetAsync: `MetaData.ActiveSession` still shows `OTHER-SERVER-JOBID` and `Data.lockProbe` is still `"other server"` (not overwritten). Then delete the `Player_-1000001` key in the Data Stores manager or `RemoveAsync` it.
The same write on the key of the player in the session also covers the player kick path, but that would damage the test account's save; use the test key.

## Verified
`lune run tests/run.luau` 649 passed, stylua, selene, luau-analyze clean. One Play: `StudioSaveNow` logged "saving 1 held session(s)" with no errors. `StudioFailNextLoad` not run end to end (needs a join); the source spec covers that it sits behind IsStudio and feeds the real kick branch.

## Open questions
- In a Play Solo run the player is already loading at start, so `StudioFailNextLoad` must be set in Edit mode first. Not confirmed that Edit-mode ServerStorage attributes survive into the play session (they should, as a place property); tester should confirm.

## Note from the playtester (round 2)
- `StudioFailNextLoad` clears itself only in the Play datamodel. If you set it in Edit mode, unset it
  by hand afterwards or every later Play fails to load.
- `UpdateAsync`/`RemoveAsync` on the store are forbidden from the Edit datamodel (502); run them from
  the Play server.
