# Handoff 90 - scripter, F22 Live kill switches

## What changed
- `src/Shared/FlagRules.luau` (new, pure): `keyFor`, `resolve` (off-only merge, ignores unknown names and non-booleans), `new`, `apply` (state machine, last-good on failure, backoff), `retryDelay`.
- `src/Server/Services/FlagService.luau` (new): the only reader of `Config.Flags` and `ConfigService`. `get`, `killSwitches`, `onChanged`, `start`. First in `Main.server.luau` order.
- `src/Shared/Config.luau`: new `LiveFlags` table; header comment updated. `Config.Flags` unchanged.
- `src/Server/StudioFlags.luau` now delegates to FlagService (kept as the facade so existing call sites and source specs stay valid); new `StudioFlags.get(name)`.
- Call sites moved to the live path: MatchmakingService (GetRaidTargets gate, acquireLock, revenge check), PurchaseService.policyOf (also feeds ProcessReceipt's `canGrant`), NotificationService `enabled`, IncomeService. Raid start sites (RaidService.liveAllowed, AsyncRaid.startRaid, EscrowService.canStartTransfer) already went through `StudioFlags.killSwitches()`, now live.
- IncomeService: cached `purchasesEnabled`, changed only by the `onPurchasesFlag` listener (inside the glow helper block), which accrues every loaded player at the OLD setting before swapping.
- `docs/contracts.md` Kill switches section updated; `tests/specs/FlagRules.spec.luau` + `tests/run.luau` entry (11 tests).

## ConfigService API check
Reference pages confirm: `ConfigService:GetConfigAsync()` (yields), `ConfigSnapshot:GetValue(key)`, `:Refresh()`, event `UpdateAvailable`, property `Error` (Enum.ConfigSnapshotErrorState.None / LoadFailed), `Outdated`. Names match ARCH. Not documented on those pages: no-config behaviour, key rules, boolean support, Studio support. So every call is under pcall, `Error ~= None` counts as failure, non-booleans are ignored. NOT verified against a real dashboard config: owner should create boolean keys `flag_raids` etc. once and confirm.

## How each flag reacts live
- raids off: new live grabs (RaidService), async raids (AsyncRaid.startRaid), escrow `canStartTransfer`, GetRaidTargets, acquireLock, live revenge entry all refuse with SwitchedOff on the next call. Recovery and `advance` never read a flag, so Pending/Debited transfers finish.
- asyncRaids: committed false so stays off; a live false only matters for the Studio switch (`StudioAsyncRaids`), which is also blocked by `StudioFlagOff_asyncRaids`.
- purchases: committed false, stays off in a live server. If ever committed true, a live false makes `policyOf` say off: offers/perks hide, ProcessReceipt `canGrant` refuses (NotProcessedYet-style retry), Glow factor drops to 1 with accrue-first.
- notifications: `enabled()` reads the live flag per send.
- events: no separate flag exists today.

## Studio flip
ServerStorage attribute `StudioFlagOff_<name> = true` on the running server (execute_luau in server context) forces that flag off; set nil to release. Studio never calls ConfigService unless `ServerStorage.StudioUseLiveConfig` (attribute or BoolValue) is true. Off-only: it cannot turn a committed-off flag on. Because purchases is committed off, the purchases-off proof in Studio needs the existing PurchaseService test hook (`flag` override = on) first, which sets `studio.flag`; that override wins over the live flag in `policyOf`. So purchases-off is demonstrable via the live flag only if the playtest edits... see open questions.

## Playtester steps
1. Play with a raider and a defender den (or one client with a test raid). Confirm a live grab works (raids on). In the server console log look for `[FlagService]` lines.
2. Start a grab/escape so a transfer is in flight, then on the server run `game.ServerStorage:SetAttribute("StudioFlagOff_raids", true)`. Output must print `[FlagService] raids on -> off (studio override)`. The in-flight escape still commits (EscrowService record reaches Committed, critter appears once).
3. Try a new grab and open the portal: both refused (SwitchedOff, empty targets). Then set the attribute to nil: raids work again within a second.
4. Purchases: committed false, so check `PurchaseService.policyOf` via the test hook reports `purchasesEnabled false`; with `StudioFlagOff_purchases = true` it stays false. Full purchases-off-from-on needs the owner (see below).
5. Confirm no Output errors on start.

## Open questions / left
- Rojo is not serving (only `rojo sourcemap --watch`), so I did not sync or run in Studio. Four checks pass: Lune 785/0, stylua, selene 0/0, luau-analyze clean. Server start untested in Studio.
- `studio.flag` in PurchaseService (test hook) overrides FlagService, so a live purchases-off cannot be seen through the hook; a Studio proof of the live purchases gate needs that override cleared. Consider letting the hook respect `StudioFlagOff_purchases`.
- Retry after a failed first fetch waits for the next 30 s poll tick, not the 5 s backoff (nextRetryAt only gates, poll granularity is 30 s).
- Real ConfigService behaviour (no config published, key rules) is unverified; owner must create the `flag_*` keys.
- Reviewer pass is due (contract change).

## Fix round 1
1. Purchases: `PurchaseService.policyOf` is now `(studio.flag or FlagService.get("purchases")) and not FlagService.studioForcedOff("purchases")`. New `FlagService.studioForcedOff(name)` (Studio only, false live). ProcessReceipt `canGrant` goes through policyOf, so it refuses too.
2. In-flight transfer: no new code. The existing Studio hook `ServerStorage.StudioEscrowPause = "<checkpoint>"` (EscrowService, Studio only, no remote) already parks a drive after the record is written; clearing it resumes the drive. Raids-off never touches a record, so it settles once.
3. Retry: with no snapshot, the poll loop now ticks every 1 s and fetches when `nextRetryAt` is due (5, 10, 20... s backoff).
Verified: four checks clean (Lune 785/0), Rojo synced, server start clean, `[FlagService] raids on -> off / off -> on (studio override)` printed on a running server (only the known 203785492 asset warning).

### Playtester steps
Purchases: (a) server: `ServerStorage.ReceiptTestHook:Invoke("flag","on")`; `policyOf(userId).purchasesEnabled` is true. (b) `ServerStorage:SetAttribute("StudioFlagOff_purchases", true)`: policyOf false; a ProcessReceipt for a test product is refused (logged "refused receipt ... (off)"). (c) set the attribute to nil: policyOf true again; then `Invoke("flag","reset")`.
In-flight: (1) `ServerStorage:SetAttribute("StudioEscrowPause","deliveredDebit")` and `StudioAsyncRaids=true` or use a live transfer with a name from `Escrow.advance` checkpoints (see EscrowService header). (2) Start `transferLive`/`transferAsync` with a raidId; the Output shows "Studio pause: <raidId> waits at ...". (3) `SetAttribute("StudioFlagOff_raids", true)`: a new transfer is refused (SwitchedOff). (4) `SetAttribute("StudioEscrowPause", nil)`: the parked record resumes and reaches Committed once (critter in one profile only). (5) Clear `StudioFlagOff_raids`.

## Review 20 fixes
- FlagService: `doFetch` (the whole read, including the `Enum.ConfigSnapshotErrorState` check) runs only under `pcall(doFetch)`; the poll loop body is `pcall(pollTick)`, so a throw can never end polling. Cadence kept: 1 s tick, fetch when `nextRetryAt` is due; Refresh every `pollSeconds`.
- Watchdog: a fetch still pending after `retryMaxSeconds` clears `fetching`, counts as a failure and is retried; a late result is dropped if a snapshot already arrived.
- Nits: Studio override commits keep `failures`/`nextRetryAt`/`loadedAt`; unknown flag names warn once; NotificationService `enabled()` honours `StudioFlagOff_notifications` over the hook; PurchaseService comment corrected; ARCH.md renamed to `StudioFlagOff_` (scenarios 2-6 reworded).
- Specs: new `FlagServiceSource.spec` (every file under src/Server, Shared/Client, Net, no remotes, GetAttribute behind IsStudio, pcall on GetConfigAsync/Refresh, UpdateAvailable, start order). `FlagRules.spec` gains the 1,000-case seeded property run, real `Config.Flags` stay false, failure before any success. Economy spec: 100 s boosted, flip with accrue-first, 100 s at 1. EscrowKillSwitch: flip at every checkpoint of a Live advance and an Async recover; always Committed, one place, Glow conserved.
- Not testable without Studio: the live `GetConfigAsync` path (watchdog, pcall behaviour on a real throw) and the dashboard round-trip. Owner list item 4 stands.
- Checks: Lune 795/0, stylua, selene 0, luau-analyze clean. Rojo synced; server start clean; raids off->on flip printed on a running server. (My first play run used pre-sync code; the second ran the new code.)
