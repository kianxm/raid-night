# 31 scripter: lockpick off at launch (F10)

Changed: `Config.Gear.items.lockpick.enabled = false` (DECISIONS 2026-11-30); contracts.md default column now `false`.
Config is deep-frozen, so a playtest cannot mutate it. Added a Studio-only switch in `src/Server/Raid/Gear.luau`:
`GearTestHook` command `lockpick on|off` (server memory only, honoured only when RunService:IsStudio(); no attribute, so the RaidServiceSource spec holds).
Specs: `tests/specs/GearRules.spec.luau` `use()` helper now passes an all-on gear copy by default; the kill-switch spec asserts the real default is off and refused (`gear = NIL`). No assertion weakened.
Verify: lune 713 pass, stylua, selene, luau-analyze clean.
Playtest recipe: in Studio server context, `game.ServerStorage.GearTestHook:Invoke("lockpick","on")`, then `("level",1)`, `("use","lockpick")`. Switch refusal: `("lockpick","off")` (or never turn it on) then use -> refused SwitchedOff.
Open: buying the lockpick (UpgradeGear) still reads Config and stays refused; testers use `level` instead.
