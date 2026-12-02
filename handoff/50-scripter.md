# 50 scripter: F15 buyEggPrice 50 -> 10

Applied per DECISIONS 2026-12-01 and design/decisions/first-collect-wait.md. No other price changed.

## Files
- src/Shared/Config.luau: `Onboarding.buyEggPrice` 10, comment updated.
- docs/contracts.md line 1090: default `10`.
- design/GDD.md lines 52 and 132 (the "131" in the decision is now 132): 10 instead of 50.
- tools/sim/onboarding.luau: added 10 to `PRICES`.
- No spec or client text hard-coded 50 for this step (OnboardingEgg.spec reads Config; Strings.starterDeal has no number).

## Onboarding sim (lune run tools/sim/onboarding.luau)
Price 10, floor model: buyEgg 0:35 at 1 Glow/s (was 1:05 at 50); stealHome 0:47 at every rate
(was 1:17 / 0:52 / 0:47). Studio model: buyEgg 1:18 (was 1:44), stealHome 1:45 at every rate.
Zero idle after the first Collect; the 0:35 is the model's 30 s collect plus 5 s buy overhead.

## Checks
lune tests 740 passed 0 failed; stylua --check clean; selene 0 warnings; luau-analyze clean.

## Studio
Config length/hash in Studio 14066/1119388619 equals the file (Rojo had already synced it); contains `buyEggPrice = 10,`. save_place done (version 8, not published). No playtest run.

## Open
Reviewer pass on the contract change (CLAUDE.md). design/F15-fixlist.md is untracked and was not committed.
