# 22 scripter: F08 fix round 1

## What changed
One server helper now decides "async raids on": `src/Server/StudioFlags.luau`
(`asyncRaidsOn()` = `Config.Flags.asyncRaids` OR (`RunService:IsStudio()` AND ServerStorage attribute
`StudioAsyncRaids == true`); `killSwitches()` = `{ raids = Config.Flags.raids, asyncRaids = asyncRaidsOn() }`).
The master `raids` switch is never overridden. `Config.Flags` values are unchanged.

Used at:
- `src/Server/Services/MatchmakingService.luau` onGetRaidTargets (GetRaidTargets gate) and the live-revenge `check` flags
- `src/Server/Raid/AsyncRaid.luau` startRaid (`Escrow.canStartTransfer(StudioFlags.killSwitches(), "Async", ...)`)
- `src/Server/Services/EscrowService.luau` canStartTransfer (now delegates; old inline attribute read removed)
- `src/Server/Services/RaidService.luau` liveAllowed (live revenge needs asyncRaids; same switch)

Tests: source-guard specs `RaidServiceSource` and `EscrowKillSwitch` updated to the new shape (no direct
`Config.Flags` reads in raid/escrow code). `docs/contracts.md` playtest-switch note updated.

## How a tester turns it on
In a Studio playtest (server), set the ServerStorage attribute `StudioAsyncRaids` = true (boolean), then
open the portal. Clear it afterwards. Ignored outside Studio.

## Verify
`lune run tests/run.luau` 702 passed; stylua, selene, luau-analyze clean. Re-run scenario 13.

## Open questions
None.
