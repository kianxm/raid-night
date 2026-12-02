# 47 Scripter: F14 fix round 2 (review 14)

Changed (src): `Shared/Analytics.luau`, `Server/Services/AnalyticsService.luau`, `NotificationService.luau`, `EscrowService.luau`. Also `docs/contracts.md`, `design/ANALYTICS.md`, `tests/specs/Analytics.spec.luau`, `AnalyticsServiceSource.spec.luau`.

1. Blocker: `LossReport.raiderUserId` (EscrowService passes it). NotificationService `trackLoss` logs `notification_sent` (Sent/Throttled/Capped) on the defender if in this server, else on the raider, with new field `attributedTo` Defender/Raider (3 slots, 18 combinations). `fromNotification` keeps it (default Defender). `AnalyticsService.noPlayerCount()` counts "no Player here" drops apart from `droppedCount()`. DenRaided for an offline defender: NOT attributed (the defender's stored balance is in another server; the raider's would be misreported). Documented in code and contracts.
2. `product` is an enum `Analytics.PRODUCTS` (Config.Purchases passes + products keys + "unknown"); the `id` kind and MAX_ID_LENGTH are gone. Spec uses the real count. Spec example product is now `vip`.
3. Economy events draw on their own bucket (burst 10, 5/min; events stay 20 and 15/min; total 20/min). `Analytics.newEconomyBudget`, constants `ECONOMY_BUDGET_*`.
4. Nits: sessionEnded arithmetic in pcall (non-number now = 0s) and forgets first; playerOf refuses a Player whose Parent is not Players; PlayerRemoving defers a final clear of any session an event recreated. ANALYTICS.md notification_sent row mentions Capped; purchase_refused row added (spec now counts 18 names, EXTRA_EVENTS removed).

Verify: four commands clean (737 passed). Studio: set ServerStorage attribute StudioAnalyticsLog true, run NotificationTestHook `loss` with a defenderUserId NOT in the server (and a raiderUserId). Expect Output `[Analytics] notification_sent 1 Category - revenge | Result - ... | Logged on - Raider for <raider id>`. With the playtester as defender: `Logged on - Defender`.
Hook: `loss` takes an optional 6th arg raiderUserId (default the first player here), so a defender id not in the server logs on that player. Without it the event is dropped and counted in noPlayerCount.
