# 27 scripter: F09 fix round 2 (unseen raid log lost on login)
Cause: confirmed by code reading (not replayed in Studio). `onGetRaidLog` returned `{}` when the profile was not loaded, and the client took that as the real log (no badge, no auto-open). It also marked the log seen on every call, so any background or early fetch consumed the unseen state.
Changes:
- `GetRaidLog(markSeen: boolean?) -> { RaidLogEntry }?`. nil = not ready (profile not loaded, or rate limited); never an empty list for an unloaded profile. Marks seen only when `markSeen == true`.
- `RaidApi.getRaidLog(markSeen)` returns nil on not ready (also when the remote does not exist yet).
- `RaidLogController`: `fetchLog` retries with backoff (0.25 s growing to 5 s, 12 tries, about 40 s). Login fetch sends markSeen=false, so the badge and "New" rows come from the real log. Tapping Raid Log or the PC feed sends markSeen=true. If the login while-away panel actually opens, a follow-up markSeen=true call is made. RaidLogSeenAt attribute still keeps its load value, so New pills last the session.
- Contract: `docs/contracts.md` (GetRaidLog row, raidLogSeenAt note) and the `Net.luau` comment updated. No Types or Config key change; no pure logic touched, so no new spec.
Files: src/Server/Raid/AsyncRaid.luau, src/Shared/Net.luau, src/Client/Raid/RaidApi.luau, src/Client/Controllers/RaidLogController.luau, docs/contracts.md.
Verify: seed an unseen Incoming entry, fresh login, do NOT probe GetRaidLog: red badge on Raid Log within a few seconds, panel auto-opens with New pill on the entry; profile raidLogSeenAt advances only after the panel opens. Relog: no badge. Open via button: marks seen. Rate limit unchanged (a retry loop uses at most 12 calls over the window).
Open questions: a login with a stuck profile load gives up after about 40 s with no badge; the next button tap still works. Four commands clean (Lune 711 passed).
