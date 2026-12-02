# 33 scripter: F10 review 10 fixes

## What changed
- Should-fix 1: new `tests/specs/GearSwitchesSource.spec.luau` (registered in `tests/run.luau`): `GearSwitches.active()` keeps `RunService:IsStudio() and`; `GearSwitches.set(` appears only inside `testHook` in Gear.luau; IncomeService's Memory-only override; charges fill from one place.
- Should-fix 3: `GearRules.asyncCharges(id, level)` returns 0 for level < 1 (or non-finite). `Gear.fillCharges(player, raidId)` replaces the lazy `chargesFor`; AsyncRaid `enterPocket` calls it once after `raids[player] = raid`. Mid-raid buy/upgrade changes charges only from the next raid. Hook `reset` refills an in-raid player's charges. Lune cases added in GearRules.spec.
- Nit 4: IncomeService's `GEAR_SHOP.switchedOn` uses `GearSwitches.effective()` only when `DataService.persistence() == "Memory"`, else `Config.Gear`. PurchaseSource.spec pattern updated.
- Nit 5: Gear.luau `raycastSolid` (grapple line-of-sight and ground probe) skips CanCollide=false parts (up to 8 skips).
- docs/contracts.md updated (charges, level 0, Memory-only override, grapple probe).
- Config defaults and Config.Flags untouched.

## Files
src/Server/Raid/Gear.luau, src/Server/Raid/AsyncRaid.luau, src/Server/Services/IncomeService.luau, src/Shared/GearRules.luau, tests/run.luau, tests/specs/GearRules.spec.luau, tests/specs/GearSwitchesSource.spec.luau (new), tests/specs/PurchaseSource.spec.luau, docs/contracts.md.

## Verify
Four commands clean: lune 719 passed, stylua, selene, luau-analyze. Not played in Studio.
Playtester: start a pocket raid with a level-1 smoke: GetGear shows 1 charge at once; buy/upgrade mid-raid, charges unchanged; level-0 item shows 0 and UseGear gives NoCharges/NotOwned; grapple onto a spot near a non-colliding volume lands on real ground.

## Open questions
- Should-fix 2 (real grapple then grab, client-aimed) is not addressed here; still needs a Studio run.
- A GetGear before the fill (not possible in a raid) would show nil/missing charges, treated as 0.
