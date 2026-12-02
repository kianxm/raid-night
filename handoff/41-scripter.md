# 41 scripter: F13 Studio notification hook

## What changed
- `src/Server/Services/NotificationService.luau`: Studio-only `ServerStorage.NotificationTestHook` (BindableFunction), built by `installTestHook()` only when `RunService:IsStudio()`. Commands are in the header comment above it.
- In-memory `studio` override table (flag, would-send log, decision trace, claim, opt-in readout). Config is untouched; `Config.Flags.notifications` stays false.
- While `flag on`: `enabled()` is true, `activeStore()` is nil (memory only, no DataStore read or write), and `postNotification` records a would-send entry before it reads the secret or calls HTTP. There is one HTTP call site and a source spec guards the order.
- Launch data seam: `raidIdFromJoinData` (shared by `launchRaidId`, behaviour unchanged) and new `NotificationService.checkLaunch(player, joinData) -> (raidId?, reason)`: well-formed `revenge:<id>` AND the player's own profile still holds the token (`Matchmaking.liveRevengeToken`, no block list). The hook calls it.
- Minimal fixes: (1) `withLock` dropped the cache of an offline defender even with no store, losing the daily claim in memory-only mode; it now keeps it when there is no store. (2) `PlayerRemoving` cleanup is connected even when the flag is off at start (the hook can turn it on later).
- `tests/specs/NotificationSource.spec.luau` (registered in `tests/run.luau`): hook Studio-only, override written only by `setFlag`, record-before-HTTP, flag false in Config. No Types/Net/Config changes, so `docs/contracts.md` is unchanged.

## Hook usage (execute_luau, datamodel Server, during Play; `uid` = a real player's UserId)
```lua
local H = game:GetService("ServerStorage").NotificationTestHook
local uid = game.Players:GetPlayers()[1].UserId
H:Invoke("flag", "on")                      -- or "off" (kill switch) / "reset" (Config value)
H:Invoke("state", uid)                      -- opt-in pending/pushes/shown/accepted/promptedAt, day key, lastSentDay, claimed, claim (raid/critter/raider), seenRaids, wouldSend log, decision trace
H:Invoke("optInResult", uid, true)          -- or (uid, false) declined; (uid, false, false) = prompt never shown. Only counts while a prompt is pending
H:Invoke("launchData", uid, { LaunchData = "revenge:studio-revenge" })   -- valid only if the profile holds that token
H:Invoke("launchData", uid, "revenge:forged-id")      -- refused (NoToken); "junk" -> NotRevengeLaunch; a long/odd id -> NotRevengeLaunch/Invalid
H:Invoke("successfulRaid", uid, 1)          -- the opt-in rule for lifetime count 1 (2+ never prompts)
H:Invoke("loss", uid, "Critter", "raidA", "Nox", "Moth")  -- real onLoss: dedupe, claim, would-send
H:Invoke("resetDay", uid)                   -- frees today's slot, clears claim and would-send log
H:Invoke("reset", uid)                      -- forgets everything (also the 30-day promptedAt)
```
`optInResult`, `successfulRaid`, `loss`, `resetDay`, `reset` refuse unless `flag on` (so they can never reach a real send or the DataStore). `state` and `launchData` always work.

Checked in Studio (Play, one client): flag on; forged id -> `refused (NoToken)`; junk -> `NotRevengeLaunch`; `successfulRaid 2` -> no prompt; `1` -> pushed (pending true); `optInResult true` -> pending false, shown/accepted true, promptedAt set; loss `raidA` -> claimed, one would-send with `launch revenge:raidA`; loss `raidB` same day -> `Skip DailyCapSpent`, still one entry; `resetDay` -> unclaimed. Output clean.

## Triggering the scenarios
- **First real raid -> opt-in card (real path):** `ServerStorage` attribute `StudioMemoryProfiles = true` and `StudioAsyncRaids = true` before Play; `H:Invoke("flag","on")`; `MatchmakingTestHook:Invoke("seed")` (dens -1000101/-1000102); raider needs denLevel >= minDenLevel and an aged `createdAt` (new-player protection, 48 h); raid the seeded den from the portal and escape with loot. `RaidEvents.succeeded` counts it and calls `onSuccessfulRaid(player, 1)`; the card appears on the client and `state` shows `pushes 1`. The tutorial steal never counts. Fallback with no raid: `successfulRaid uid 1`. If the card does not appear a second time, `reset uid` (the 30-day clock).
- **Two critter losses in one day:** the real path cannot do it on one client. `EscrowService.announceDebit` skips test ids (`<= 0`), and a real loss needs a second real account as the raider (deferred multiplayer test). On the test place use `loss` twice with different raidIds: first = Send, claimed; second = `Skip DailyCapSpent`. Same raidId twice = duplicate, ignored (seenRaids). A `Glow` loss only sets glowLossPending (storage category is off).
- **Valid launch data:** `MatchmakingTestHook:Invoke("seed")` puts a token `studio-revenge` on your profile; `launchData uid {LaunchData="revenge:studio-revenge"}` -> accepted. After `MatchmakingTestHook clear` -> `NoToken`.

## Open questions / left
- **Launch data (closed server side, second commit):** `NotificationService.deliverLaunch(player, joinData)` runs once per join from `DataService.onProfileLoaded` (only while the notifications flag is on): `checkLaunch`, then on a pass `Net.Pushes.OpenRevenge:FireClient(player, raidId)`. Forged/stale/other-player/malformed data sends nothing; revenge-shaped data that fails logs a `warn`. The hook's `launchData` goes through the same function; `state` shows `openRevenge pushed [...]`. New push added to `Net.luau` and `docs/contracts.md`.
- **CLIENT MUST (ui-builder):** `Remotes:WaitForChild("OpenRevenge").OnClientEvent:Connect(function(raidId: string) ...)`. Validate `type(raidId) == "string"`, then open the revenge screen for that raid (the RevengeController flow / RevengeSheet); the Revenge button then calls `RaidApi.joinRevengeServer(raidId)` or the async raid, and the server re-checks again. Show nothing if the push never arrives. It can arrive once, shortly after load, so connect early (RevengeController starts first). Test: `H:Invoke("flag","on")`, `MatchmakingTestHook seed`, `H:Invoke("launchData", uid, "revenge:studio-revenge")`.
- Verified in Studio: remote exists; flag off -> `refused (Off)`; forged -> `refused (NoToken)`; non-launch -> `NotRevengeLaunch`. The valid push (needs `StudioMemoryProfiles` + seed) was not run.
- `checkLaunch` ignores the block list that `MatchmakingService.check` applies (that function is local there); fine for a hook verdict, align if the handler is built.
- A real send still needs the owner's key (`NotificationsApiKey`) and message ids (`MESSAGE_IDS` empty): not run, by design. The opt-in prompt's real return value stays unconfirmed (the hook fakes it).

## Review 13 fixes (appended)
- **Should-fix 1:** `withLock` is now a per-user queue (max 20): overlapping events for one user wait their turn instead of vanishing, so a critter loss during a Glow-only hold, or a saved prompt time, is no longer dropped. Covers nit 5 (`onSuccessfulRaid` too). Hook `settle` waits on the queue.
- **Should-fix 2:** `notification_join` is tracked only in `deliverLaunch` after `checkLaunch` passes (once per join). `launchRaidId` and `raidIdFromJoinData` are pure reads.
- **Should-fix 3:** Creator Hub (ExperienceNotificationService, fetched 2026-12-01): "PromptOptIn():()" (no return value) and "OptInPromptClosed():[RBXScriptSignal]" (no arguments; the page's only description is a sample comment, "Listen to opt-in prompt closed event"). So `result == true` was always false. `OptInController` now connects `OptInPromptClosed`, calls `PromptOptIn`, waits (max 120 s) for the close, then calls `CanPromptOptInAsync` again: `false` is reported as `accepted = true`. This is a heuristic (a throttled or otherwise blocked state also reads false); it only affects the `optin_result` analytics, never `promptedAt`. Still not confirmed in Studio (no run, per the coordinator).
- **Nit 4:** contracts OpenRevenge row notes blocks are not checked at launch. **Nit 9:** `onLoss` and `onStorageSample` capture the hook mode at entry (`recordOnly`), and `postNotification` records if it was set at entry or is set now, so a later `flag reset` cannot make an in-flight event real.
- Spec: `NotificationSource.spec.luau` gains the queue and join-tracking guards and the new record-only pattern. Not run in Studio.
