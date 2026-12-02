# F01 "a failed load kicks the player and writes nothing" - PASS (round 2)

Tester, 2026-11-30. Studio place Raid Night, Rojo from main (hook commit 529ab07). Tester account 11086525754, key
`Player_11086525754` in store `PlayerProfiles` (real DataStore, API services on).

Before (GetAsync, Edit mode): glow 130492, denLevel 2, 14 critters, MetaData.ActiveSession nil, SessionLoadCount 32,
LastUpdate 1796106840, key Version `08DF34C3BE86005C.0000000048.08DF4F7515A9B3A1.01`.

Act: Edit mode `ServerStorage:SetAttribute("StudioFailNextLoad", true)`, then Play (the attribute DID carry into Play).
Server Output, exact:
```
[DataService] STUDIO TEST HOOK: StudioFailNextLoad injected a load failure for 11086525754
[DataService] StartSessionAsync errored for 11086525754: injected by StudioFailNextLoad
[DataService] could not load profile for 11086525754; kicking
Server Kick Message: We couldn't load your save, so we stopped before anything changed. Nothing was lost. Please rejoin in a minute.; Metadata:
```
No `[DataService] loaded` line and no `releasing` line for the player. Server `#Players:GetPlayers()` = 0, attribute read nil afterwards.

After (GetAsync from the Server datamodel): Version `08DF34C3BE86005C.0000000048.08DF4F7515A9B3A1.01` (identical), LastUpdate 1796106840,
SessionLoadCount 32, ActiveSession nil, glow 130492, denLevel 2. Same key version = no write of any kind, so "writes nothing" is observed
(not even a session lock or a load count bump).

Next join (after clearing the hook): `[DataService] loaded 11086525754 (schema 1, glow 130492)`. Screenshot of that normal join, HUD shows 130.4K Glow:
/Users/kianmalakooti/.claude/projects/-Users-kianmalakooti-Code-raid-night/3ac008a5-909b-4961-b18f-ba3e5c85138a/tool-results/mcp-Roblox_Studio-blob-1796107089393-vmd4qx.jpg
Kick-time screenshot (Studio keeps showing the character after a server-side kick, so it proves little):
/Users/kianmalakooti/.claude/projects/-Users-kianmalakooti-Code-raid-night/3ac008a5-909b-4961-b18f-ba3e5c85138a/tool-results/mcp-Roblox_Studio-blob-1796106922684-4e6m0l.jpg

Notes: (1) The attribute cleared itself in the Play datamodel only; the Edit-mode value stayed `true` and had to be unset by hand (done; both hooks now unset).
(2) The client Output showed no errors in any run. Result: PASS.
