# 46 Scripter: F14 fix round 1 (notification_sent Capped)

Changed: `src/Shared/Analytics.luau` (result enum now Sent/Throttled/Capped), `src/Server/Services/NotificationService.luau` (loss path: Skip with reason DailyCapSpent logs notification_sent category revenge, result Capped, once, via track -> AnalyticsService.trackNotification; other skip reasons not logged; Throttled kept for claim-race), `docs/contracts.md` (result values), `tests/specs/Analytics.spec.luau` (Capped validates, unknown result fails; no new spec file).
Storage path: its daily-cap outcome is Hold, not Skip, so it is not logged (would fire every sample). Open question: log it too?
Verify: four commands clean (734 passed). Studio: both scripts mirrored, length+hash match files (Analytics 25447/1669020985, NotificationService 34062/197775332), place saved (version 5, not published).
