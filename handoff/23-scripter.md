# 23 scripter: F08 fix round 2 (server and shared)

## What changed (file:line)
1. Blocker 1
   - (a) `src/Shared/Escrow.luau:231` `shieldedAsync` (non-revenge Async, `now < defender.shieldUntil`): no critter (233), Glow 0 (255), returns before `recordIncoming`, still writes `appliedTransfers`. The raider's credit is then empty (no critter, no Glow, nothing recorded), so no phantom loot; the escape shows `escaped=false, glow 0`. Specs: `Escrow.spec` "async debit on a shielded den takes nothing; a revenge one still takes" + idempotency; `EscrowSimulation.spec` invariants updated (new `asyncShielded` stat must be > 0).
   - (b) Chosen: shield kept in the `RaidLocks` value. `Matchmaking.luau:378` `lockCheck` (refuses "Shielded" unless revenge), `:405` `lockAfterRelease(.., shieldUntil)` (merge, never lowers), `:417` `releaseTtl` (TTL = shield remaining). `MatchmakingService.luau:483` `acquireLock(.., isRevenge)`, `:516` `releaseLock(.., shieldUntil)`. `AsyncRaid.luau:316` releases with `outcome.shieldUntil`; `:599` passes `isRevenge`. A revenge raid's lock carries the old shield on.
   - (c) `Config.luau:68` `lockTtlSeconds` 240 -> 360; `MatchmakingService.luau:510` `refreshLock`, called at `AsyncRaid.luau:291` before `onEscape`.
2. Power band: `RaidRules.luau:826` (`OutOfBand`, new field `AsyncStart.inBand`, revenge exempt); `Matchmaking.luau:426` `inBand`; set at `AsyncRaid.luau:588`. (RaidRules cannot require Matchmaking: circular, so the caller computes `inBand`.) Specs in `AsyncRaidRules.spec`.
3. `MatchmakingService.luau:549` `getPresence -> (row, ok)`; `AsyncRaid.luau:563` refuses unless `presenceOk == true`. Other callers (337, 670, 871) take only the first value, unchanged. Source guard spec updated.
4. `src/Server/Raid/Pocket.luau:145` prompt named "StealPrompt" (the client reads only the name; ActionText/Hold unchanged, Triggered still drives the grab). Source-guard spec added.
`docs/contracts.md` updated (Escrow invariant 5, RaidLocks row and bullets, getPresence, StartRaid band check). Specs registered already (existing files). Nits 5-7 untouched.

## Verify
`lune run tests/run.luau` 708 passed; stylua, selene, luau-analyze clean.

## One-server test recipe (playtester)
Caveat: in Studio Memory persistence (StudioMemoryProfiles) the RaidLocks map is in-process memory, so a restart wipes the lock shield too. The lock path is only observable with real MemoryStore (persistence "DataStore") or two servers (deferred list). Studio can check:
- Shield refusal at start: set StudioAsyncRaids, escape from the test den once, `StartRaid` the same den again -> refused `Shielded` (any of recentShields, profile, lock).
- Forced debit on a shielded den (the part restart-free): after that escape, call `EscrowService.transferAsync` for the same den with a new raidId from the command bar (server), or fire the matchmaking `lock` hook then the raid; expected: raider credit empty, defender `stored`, critters, `shieldUntil`, raidLog unchanged. Revenge (token) raid still takes. The pure rule is proven by the specs; this is a smoke check.
- Pocket: grab UI (Hold chip + bar) now appears on the pad; re-run first-timer step 5.

## Open questions
- An empty credit on a shielded den still reports `shieldUntil = now + 4 h` from `asyncEscapeOutcome` (existing spec says an Async debit always shields), so the lock's stored shield can run past the profile's real one in that rare race. Harmless to raiders; say if you want it zeroed.
- Client shows an escape with nothing moved as a plain failure; no "den was shielded" copy (client work).

## Part 2 (StartRaid refusal reasons, revenge check)
- `StartRaid` now answers `{ reason }` (`Net.RaidRefusal`) on a refused well-formed call: `RaidRules.publicRefusal` maps to Shielded (also new-player protection and loss cap), OutOfBand, Locked, PairLimit, SwitchedOff, RevengeExpired, else `Unavailable` (Blocked, NoSnapshot, DefenderOnline, PresenceUnknown, ... never named). Bad types and rate limit still return nil. `AsyncRaid.luau` onStartRaid, `RaidRules.luau` publicRefusal, `Net.luau`, `docs/contracts.md`, spec in `AsyncRaidRules.spec`. Client: add a string for `Unavailable`/`SwitchedOff`/`RevengeExpired` if wanted; unknown codes read the generic line.
- Revenge "did nothing": not a server bug. In a Studio playtest (memory profiles, asyncRaids on) after `MatchmakingTestHook seed`, `targets` listed the revenge row and `AsyncRaidTestHook start -1000102 studio-revenge` started a raid (1 critter). The seed token is valid (target -1000102, 24 h, bypass unused). The portal's revenge row goes through RevengeController.begin -> startAsync -> RaidApi.startRaid(userId, raidId), which looks right in code; the likely cause is the ui run (StudioAsyncRaids not set at that moment, or a tap that never reached the button). Not reproduced; with refusal reasons now returned the toast will say why.

## Part 3 (re-review fixes N1-N4)
- N1: `MatchmakingService.luau:483` `acquireLock` returns the lock's shield as a 3rd value; `AsyncRaid.luau:100` `lockShields[raidId]`, set at `:609`, every release uses it: end `:320-323` (`max(carried, outcome.shieldUntil)`, TTL = remaining), failed entry `:612`, shutdown `:766`. Spec `Matchmaking.spec` "a revenge raid that ends without escaping ...".
- N2: `RaidRules.luau` `canStartAsync` now runs OutOfBand, revenge token, `canRaid`, NothingOnPad, then Blocked, DefenderOnline. Spec `AsyncRaidRules.spec` "private refusals come last ...".
- N3: `EscrowService.luau:467` `raided_offline` only when the debit moved something.
- N4: `RaidRules.luau` `asyncEscapeOutcome` comment fixed. Empty-shielded credit's `shieldUntil` left as is.
- Docs: `docs/contracts.md` RaidLocks row and bullets, StartRaid check order.
