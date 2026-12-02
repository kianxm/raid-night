# 62 scripter: F25 Rebirth, server and shared side

## What changed
- `Net.Requests.Rebirth` (RemoteFunction, `() -> (boolean, string?)`), limit `Net.Limits.Rebirth = 2` per 10 s. No arguments; the client sends no amounts.
- `IncomeService.rebirth` (guarded like UpgradeDen: rate limit, loaded profile, accrue first, pcall). Calls `Economy.applyRebirth` with the RaidService critter lock (`isLocked`) as the D-026 check: carried critters and critters in an unsettled escrow refuse it. A repeat finds den level 1, so it is refused as not eligible.
- After success: `rebirth` event (count, days since join from `createdAt`) and Glow sink `Rebirth` (Glow + stored Glow lost) in a pcall, `push` (DenChanged, pads re-shown, den redrawn, bag critters auto-placed), then `DataService.saveNow` on a spawned thread (confirms `rebirths >= count`; autosave is the fallback). Profile is only written through the loaded profile table; DataService persists it.
- Refusal text from new pure `Economy.rebirthRefusal(reason)`: "Reach den level 50 and own a Legendary first" or "Wait until your critters are home".
- `DenState` gains `canRebirth: boolean` and `nextRebirthMultiplier: number` (Economy.denState). Current multiplier = `1 + rebirths * 0.5` (rebirths is already in DenState). The client updates from the normal `DenChanged` push; no rejoin needed.
- Studio-only hook `ServerStorage.RebirthTestHook` (BindableFunction, created only when `RunService:IsStudio()`, works only with memory profiles: set ServerStorage attribute `StudioMemoryProfiles = true` before Play, else it refuses).
  - `H:Invoke("seed", userId?)` first player by default: den level 50 plus one Legendary in the bag; pushes the state.
  - `H:Invoke("state", userId?)` level, rebirths, vaultSlots, canRebirth.
- Docs: `docs/contracts.md` (Rebirth row, DenState fields, analytics note); comments in IncomeService and EscrowService headers.

## Files
src/Shared/Net.luau, src/Shared/Economy.luau, src/Server/Services/IncomeService.luau, src/Server/Services/EscrowService.luau (comment), tests/specs/Economy.spec.luau, docs/contracts.md.

## Verify
- Four checks clean: `lune run tests/run.luau` 758 passed; stylua; selene 0/0; luau-analyze 0 errors.
- New specs: double request refused and counted once; ineligible (level 49, no Legendary) changes nothing; refusal text; DenState canRebirth / nextRebirthMultiplier before and after.
- Studio (not run by me; Rojo not connected, nothing mirrored): memory switch on, Play, `seed`, then `DenChanged.canRebirth` true; invoke `Rebirth` from the client; confirm level 1, rebirths 1, vaultSlots 2, x1.5, critters kept; second call returns false plus the reason; carry a critter (live steal) and the call returns "Wait until your critters are home". With `StudioAnalyticsLog` on, look for the `rebirth` event and the `Rebirth` sink.

## Open questions
- Escrow lock covers this server's RaidService lock only. An async raid settling on another server (open index) is not read here (a read yields). A debit works by uid, so a rebirth cannot duplicate or lose that critter, but the strict "open escrow" reading of D-026 is not enforced cross-server. Say so if you want an `EscrowService` open-index check added.
- A rebirth with 0 Glow and 0 stored logs no Rebirth sink (Analytics skips amount 0).
- Not mirrored to Studio, so no playtest run yet.

## Update: cross-server escrow check (coordinator request)
- `EscrowService.hasOpenEscrow(userId)` reads the shared `Open_<userId>` index; any entry = open. It yields and errors if unreadable. `EscrowService.start` registers it via `IncomeService.setRebirthGate` (EscrowService requires IncomeService, so no direct require).
- `IncomeService.rebirth`: checks `canRebirth`, sets a per-player in-flight flag, reads the gate in pcall, then re-accrues and runs `Economy.applyRebirth` with no yield after. A read error, a missing gate, an unloaded profile or a second request during the read refuses with "Wait until your critters are home". A double tap rebirths once.
- No pure spec possible (storage read); contracts.md Rebirth row updated. Not run in Studio.

## Round 2 (review/17)
- Should-fix 1: `Escrow.rebirthBlockers(index, records, now, staleSeconds)` (pure, spec in AsyncRaidRules.spec) blocks only on defender+Pending, raider+Debited, or a record-less entry younger than 15 min. `EscrowService.hasOpenEscrow` reads each entry's record; ignored entries `warn` with the raidId; any read error still throws, so the gate fails closed.
- Is an absent raider ever credited offline? No. A Debited record is credited only when the raider's profile is loaded on a server (the sweep needs the raider "here"; otherwise their next load recovers it). So a raid stuck on an absent raider stays Debited, and now blocks only the raider, not the defender.
- Should-fix 2: Glow `Rebirth` sink = banked `glow`; new DenGlow sink flow `DenRebirth` (Analytics.ECONOMY) = `stored`. contracts.md updated; spec asserts currencies.
- Nit 1: no critter lock registered refuses. Nit 2: `setRebirthGate` errors on a different re-registration. Nit 4: a gate "open" refusal is cached 30 s per player (cleared on leave); it only short-circuits refusals, a rebirth always goes through the gate read. Nits 3 and 5 left as is.
