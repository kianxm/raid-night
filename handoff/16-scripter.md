# 16 scripter: F05 review 05 fixes (server)

Changed
- Should-fix 1: `IncomeService.luau` collect, upgradeDen, upgradeGear, placeCritter now call `pcall(push, player)` with a `warn`, after the change is made. placeCritter runs `onboard(player, "place")` (Pad only) before the push.
- Nit 1: `setCritterLock` errors if a different function is already registered (simpler than a list). Same function again, or nil, is allowed.
- Nit 2: `Economy.applyRebirth(profile, now, isLocked?)` returns `(false, reason)` while any critter is locked, changing nothing. Only caller is the spec; rebirth is not served yet, so the future caller must pass the lock (comment in EscrowService updated).
- Nit 3: `Economy.upgradeDen` uses `if not (profile.glow >= cost)`.

Specs (tests/specs): Economy.spec (rebirth lock refusal, NaN upgrade), OnboardingEgg.spec (source check: four handlers push under pcall, place step before push). The handlers need Roblox services, so they are checked by source, not run.

Not changed: should-fix 2 (Bag as raid-proof storage) needs a decision; DenManageController nit 4 is client. No contract/Net/Types/Config changes.

Verify: `lune run tests/run.luau`, `stylua src tests tools`, `selene src`, `luau-analyze ...`. No Studio run.
