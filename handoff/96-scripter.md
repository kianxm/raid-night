# 96 scripter: pre-final nit pass (complete)

| Source | Item | Change (file) | Spec | Status |
|---|---|---|---|---|
| 06 | should-fix 5 keep move watch when root missing | RaidService.luau sampleMove | none (server code) | done |
| 06 | nit 7 stale spec comment | MoveWatch.spec.luau | n/a | done |
| 03 | nit 1 repair corrupt storedUpdatedAt/stored/glow (silent: no warn in Shared) | Profile.luau prepare | Profile.spec | done |
| 03 | nit 2 warn on clock skew | optional; Shared is pure (no warn under luau-analyze), no-clamp kept | none | skipped (optional) |
| 03 | nit 3 collect pcalls push | already in IncomeService collect | n/a | done (already) |
| 03 | nit 4 stronger spec | Economy.spec | yes | done |
| 11 | nit 5 "Collect first" | Economy.eggRefusal | OnboardingEgg.spec | done |
| 11 | nit 6 Gear.luau header | Gear.luau | n/a | done |
| 11 | nit 8 onboard buyEgg inside pcall | IncomeService buyEgg | OnboardingEgg.spec updated | done |
| 11 | nit 9 contracts BuyEgg wording | contracts.md | n/a | done |
| 12 add | nit 1 pcall Lantern Night per-player calls | PurchaseService startLanternNight | none | done |
| 12 add | nit 2 one currentEventId length rule | Economy.shopOffers | none | done |
| 13 add | should-fix 3 remainder: contracts line (upper bound) | contracts.md | n/a | done; Open Cloud send-result rate NOT built (needs real sends) |
| 13 add | nit A capture store at entry | NotificationService | source spec passes | done |
| 13 add | nits B, C (OptInController) | src/Client | n/a | skipped: client file, for ui-builder |
| 13 | nit 6 glowLossPending stale write | n/a | n/a | skipped: inert while storage notifications are off |
| 13 | nit 7 keep claimed day when request errors | NotificationService postNotification returns unknown | none | done |
| 14 add | economy refill vs auto-collect | Analytics.luau refill 10/10 | existing sum<=20 spec | done (proposed, producer to record) |
| 14 add | Session stores Player | AnalyticsService | none | done |
| 14 add | PRODUCTS key collision assert | Analytics.luau | none | done |
| 17 | nit 3 busy reason | Economy.rebirthRefusal("busy"), IncomeService | existing | done |
| 17 | nit 5 split pcall | IncomeService rebirth | n/a | done |
| 17 | nit A skip cache write if left | IncomeService | n/a | done |
| 17 | nit B unknown role blocks | Escrow.rebirthBlockers | AsyncRaidRules.spec | done |
| 20 | new nits 1-3 | FlagService fetchSerial; spec comments | n/a | done |
| 21 | nit A contracts shapes; nit B no start over unrestored snapshot; GetAttribute guard | contracts.md, EventService.startEvent, EventServiceSource.spec | yes | done |
| 09 | new nits 1-4 | AsyncRaid, RaidRules (RevengeBusy -> public "Busy"), contracts | AsyncRaidRules.spec | done |
| 07 add | nit 1 stranded read | DataService.readSaved (GetAsync, ignores ActiveSession) used by EscrowService readAbsentDebit | EscrowServiceSource.spec | done |
| 07 add | nit 3 EscrowCredit listener spec | source spec | EscrowServiceSource.spec | done |
| 07 | nit 4 void tombstone with feature id | needs a schema/design change | | skipped (reviewer + producer) |
| 07 | nit 5 missing-save Async record | needs a void path for Async | | skipped (reviewer + producer) |
| 07 | nit 6 parked leak | EscrowService sweep clears parked past 200 | none | done |
| 08 add | new 1 lock refusal order | already in code (peekLock before canStartAsync) | existing | done (already) |
| 08 add | new 2 N1 takeover spec; contracts row | Matchmaking.spec, contracts | yes | done |
| 08 | nit 5 withdraw bands | MatchmakingService withdraw -2..+1 | none | done (partial: two bands) |
| 08 | nit 6 pool SetAsync erases shield | lock carries the shield now | | skipped (moot) |
| 08 | nit 7 InFlight 0 Glow | AsyncRaid uses lootGlow estimate | none | done |
| F20 light count, F10 nit 6 (tester to annotate), F13 owner questions | | | | skipped as instructed |

Notes: client needs a "Busy" refuse string for RevengeBusy (generic line shows today); Net.luau comment at :104 lists public reasons, should add Busy (ui/reviewer pass).

## Checks
- lune run tests/run.luau: 851 passed, 0 failed
- stylua src tests tools / --check: clean
- selene src: 0 errors, 0 warnings
- luau-analyze src/Shared/*.luau src/Shared/Data/*.luau: clean

## Proposed, producer to record
- Analytics budget: events 10/min, economy 10/min (was 15/5), still 20 total, above auto-collect's 6 flows/min.
- New public StartRaid refusal "Busy" (RaidRules.Reason.RevengeBusy) for a settling revenge token; client shows the generic line until a Strings key is added. Net.luau comment at :104 should list it (not edited).
- Rebirth refusal "Checking your den, try again in a moment" for a second tap.
- Test pending: playtest should watch for TooFast after respawn (review 06 item 6).
- Studio-untested (server code): RaidService sampleMove, AsyncRaid settling set, NotificationService store capture, DataService.readSaved.

## Review 22 fixes
- Should-fix 1: `Escrow.luau` Store comment and `contracts.md` (Live Pending, absent defender) now describe `DataService.readSaved` (GetAsync, ignores ActiveSession, no retry, "held" only when loaded here or Memory mode; a saved entry proves the debit under any lock).
- Should-fix 2 (server half): `"Busy"` added to the reason list at `Net.luau:104`. Client `refuseRevengeBusy` string left to the ui pass.
- Nit 1: `RaidService.sampleMove`: a new root that has not been through `characterPlaced` gets a watch blocked until `math.huge` (fail closed; a missing entry would have meant `recentJump` false). `characterPlaced` replaces it with the real watch. Comment fixed. Studio-untested: check a normal respawn still allows grabs after the grace.
- Nit 2: `EscrowService` sweep removes only the counted stale `parked` entries.
- Nit 3: `contracts.md` typo fixed.
- Nit 4: `DataService.readSaved` header says it does not retry.
- Nit 5: new spec in `Analytics.spec.luau` ties `ECONOMY_BUDGET_REFILL_PER_MINUTE` to 3 flows x 60 / `Config.Purchases.autoCollectSeconds`.
