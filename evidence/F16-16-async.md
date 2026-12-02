# F16 scenario 16, async path: PASS (observed)
Place synced from main (0ad5e53): MatchmakingService/PurchaseService/RaidRules/Matchmaking/Economy source sizes in Studio equal the files. `lune run tests/run.luau`: 653 passed, 0 failed. Covering specs: AsyncRaidRules ("async revenge ignores the target's block list but honours the revenger's own"), Matchmaking ("live revenge ignores the target's block list but honours the revenger's own").
Setup: StudioMemoryProfiles = true, Config.Flags.asyncRaids set to true in the place's Config copy for this playtest only (Config is frozen at runtime; the place copy was restored afterwards, the file and src/ were not touched). Hooks: MatchmakingTestHook seed (token "studio-revenge" vs raider -1000102), a temporary Script calling SnapshotService.saveTest(den -1000102, {11086525754}) so the raider's snapshot lists the Studio player as blocked, AsyncRaidTestHook start.
Server Output, exact:
    [F16] saveTest with block: true blockedUserIds[1] 11086525754 == player 11086525754
    [F16] targets: 2 target(s): Test -1000102 (-1000102) power 1000 top Common revenge studio-revenge | Test -1000101 (-1000101) power 60 top Common
    [F16] normal raid on -1000102 (no token), raider list blocks me: refused: Blocked
    [F16] forged token: refused: RevengeExpired
    [F16] revenge while I block the raider (own list): refused: Blocked
    [AsyncRaid] kiddiequake started raid 9d6e3d51-fe5a-48fc-a60d-5d54ce10ad47 on -1000102 (revenge)
    [F16] REVENGE with raider's list blocking me: raid 9d6e3d51-fe5a-48fc-a60d-5d54ce10ad47: 1 critter(s), ends in 180 s
    [F16] concurrent re-use of token: refused: AlreadyRaiding
    [AsyncRaid] raid ... ended: Timeout   (no steal: token kept, second revenge then started: raid 65f77c9f-... (revenge))
    [AsyncRaid] kiddiequake grabbed dusk_mouse from pocket pad 1
    [AsyncRaid] kiddiequake dropped dusk_mouse (Escaped)
    [RaidService] async raid 65f77c9f-...: 11086525754 escaped -1000102's den (revenge): moved dusk_mouse and 10147 Glow
    after escape, same token: refused: RevengeExpired ; GetRaidTargets then lists only -1000101
Result: revenge starts and completes although the raider lists the victim; a normal raid on that target is refused (Blocked); the revenger's own block refuses; a forged or spent token is refused. Note: a raid that times out with nothing stolen does not spend the token (by design, docs/contracts.md); it is spent when the steal commits.
Client and server Output: no errors or warnings apart from the pre-existing "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type" x3.
Screenshot (Studio client view during the playtest, HUD only, not the raid pocket): /Users/kianmalakooti/.claude/projects/-Users-kianmalakooti-Code-raid-night/3ac008a5-909b-4961-b18f-ba3e5c85138a/tool-results/mcp-Roblox_Studio-blob-1796107502943-ahry13.jpg
