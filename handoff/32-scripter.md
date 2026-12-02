# 32 scripter: F10 fix 1, Studio-only gear switch overrides

## What changed
- New `src/Server/Raid/GearSwitches.luau`: server-memory overrides (`set`, `clear`, `effective`, `describe`). `effective()` returns `Config.Gear` unless `RunService:IsStudio()` and an override is set; then a Config.Gear-shaped table (`enabled`, `items.<id>.enabled`) with overrides applied. No attributes, no Config/Flags/profile writes.
- `Raid/Gear.luau`: UseGear passes `GearSwitches.effective()` to `GearRules.canUse` (replaces `studioLockpick`). `GearTestHook` gets `switch <id|all> on|off|default`; `lockpick on|off|default` is an alias. Old behaviour change: `lockpick off` now forces off (before it meant "Config default").
- `Services/IncomeService.luau`: UpgradeGear's `GEAR_SHOP.switchedOn` reads `GearSwitches.effective()`, so a switched-off item refuses upgrade and first purchase too (Economy.buyGear -> false, "SwitchedOff" path as before).
- Pure logic unchanged: `GearRules.switchedOn(gear, id)` already took the switch table as an argument.
- Tests: `tests/specs/GearRules.spec.luau` new test "every item can be switched off alone, and the global switch turns all off (SwitchedOff)" (all five items, others unaffected, global off refuses all). `PurchaseSource.spec` pattern updated for the new switch source. No new spec file, so `tests/run.luau` unchanged.
- `docs/contracts.md`: GearTestHook line and the lockpick row updated.

## Hook commands (BindableFunction ServerStorage.GearTestHook, args are command, a, b)
`switch grapple|smoke|decoy|speedCoil|lockpick on|off|default`, `switch all on|off|default`, `lockpick on|off|default`. Reply lists every effective switch. `all=off` refuses every item; `all=on` does not re-enable the lockpick (its own switch is off by default), so use `switch lockpick on`.

## Verify
Four commands clean: lune 714 passed, stylua, selene, luau-analyze. Not run in Studio (no playtest by me). In Studio: `switch decoy off`, UseGear decoy -> SwitchedOff, UpgradeGear decoy -> refused; `switch decoy default` restores.

## Open questions / notes
- GearSwitches is Roblox-dependent (RunService), so its override logic has no Lune spec; the pure rule is covered.
- Gear-level push: none. The only server pushes are `GearUsed` (effects) and `DenChanged` (den state). `GetGear` is pull-only, so the client gear bar will not update on a level change until it refetches (UI follow-up).
