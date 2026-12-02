# 100 scripter: fixlist item 45

Changed `src/Server/Raid/AsyncRaid.luau` (start-raid path): the raider's own block-list read
(`SnapshotService.blockedBy` / `SnapshotService.get`, with the fail-closed `{ targetUserId }`
fallback) now sits right after `peekLock`. The `DataService.getProfile(player.UserId)` read moved
below it, directly before `RaidRules.canStartAsync`. No other behaviour change. This is the only
site with the pattern; the revenge path shares this function (`isRevenge`).

Checks: lune 854 passed / 0 failed; stylua clean; selene 0 warnings; luau-analyze 0 errors.
Item 45 ticked in `design/F15-fixlist.md`. Not committed. Open questions: none.

## Addendum
1. `AsyncRaid.luau` ~652: added `-- yields` to the `SnapshotService.get(player.UserId)` call.
2. Wisp spawn (design/decisions/wisp-spawn.md): `Config.luau:366` `spawnEverySeconds` 20 -> 12 (value
   only; contracts.md lists keys only, no edit). `design/GDD.md` lines 391, 416-418, 476 updated
   (149 shards/h, Moon Egg 24 min, Mew 2.7 h); `tests/SCENARIOS.md:42` expected spacing 12 s (+-2 s),
   added "about 5 alive when untouched", cap 6 check kept. No Lune spec pins 20 (grep clean).
   Cap line "4.0 h" was not in the quoted GDD lines, so not added.
Checks: lune 854/0, stylua clean, selene 0, luau-analyze 0. Not committed.

## Fixlist 42: Haunted Moon ground brightness
- `src/Shared/Config.luau` event lighting: Ambient "#2A0A3D" -> "#463C78" (70,60,120), OutdoorAmbient "#3B1250" -> "#5A5096" (90,80,150). Brightness stays 1.2, no new keys. Style bible has no event-night ambient values, so the producer's numbers were used.
- `design/GDD.md` line 470 quote updated to match (scripter edit at producer request). No test quotes the old hex.
- Verify: run the event in Studio on a phone-size view; ground should read lighter purple. Owner may overturn.
