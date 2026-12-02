# 35 scripter: review 11 server fixes

Changed
- `Economy.luau`: pure `glowShortfall`, `denUpgradeRefusal`, `gearRefusal`, `REASON_MAX_LEVEL`, `REASON_UNAVAILABLE`.
- `IncomeService.luau`: `UpgradeDen` and `UpgradeGear` return `(boolean, string?)`; `guarded` passes the second value through. buyEgg/upgradeDen/upgradeGear: analytics, onboarding steps after the debit and the push share one pcall. The `buyEgg` onboarding step stays synchronous before anything else.
- `Net.luau`: `Limits.UpgradeDen = 5`; comments for the new return shape.
- `docs/contracts.md`: new `Net.Requests.UpgradeDen` row; UpgradeGear contract updated.
- Specs: three new Economy specs; OnboardingEgg source-grep specs adjusted for the pcall closure.

Reason strings: "Need N more Glow" (N = ceil), "Max level", "Not available right now" (unknown id, switched off, corrupt price). No reason (second value nil) for rate limit, unloaded profile, bad arg.

Verify: `lune run tests/run.luau` (722 pass), stylua, selene, luau-analyze clean. Not run in Studio.

For the ui-builder: the shop client should read the second return of InvokeServer for UpgradeDen/UpgradeGear and show it instead of "Couldn't upgrade now" (keep that as fallback when nil). Review should-fix 3 (stale "Need N more Glow" note on egg card, ShopController.luau:322-324) is still open.
