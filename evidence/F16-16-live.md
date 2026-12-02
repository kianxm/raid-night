# F16 scenario 16, live path: PARTIAL (single-client stand-in only; no real second client run)
Multi-client was not attempted. Used the existing stand-in den (RaidTestHook seed, MatchmakingTestHook revenge/join, which drive the real join check()). The stand-in raider -1000001 was made to list the player via SnapshotService.setBlocked(-1000001, {11086525754}).
    [F16L] stand-in blockedBy: 11086525754
    [F16L] revenge token: token studio-live-revenge vs -1000001 on plot 2
    [F16L] join here (raider lists me): Arrived ; token kept true; active true
    [F16L] live: active vs -1000001 (studio-live-revenge)
    [F16L] join here, but I block the raider (own list): Failed Unavailable; token kept true; active false
Observation: live revenge arrives though the raider lists the victim; the revenger's own block refuses (reason label shown is "Unavailable"). NOT RUN: two real clients, and the Lune live spec is the other evidence (Matchmaking.spec "live revenge ignores the target's block list...", passes).
Screenshot: /Users/kianmalakooti/.claude/projects/-Users-kianmalakooti-Code-raid-night/3ac008a5-909b-4961-b18f-ba3e5c85138a/tool-results/mcp-Roblox_Studio-blob-1796107502943-ahry13.jpg (shared with the async file)
