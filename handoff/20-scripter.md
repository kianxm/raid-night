# Handoff 20: F07 fix round 1 (server)

## What changed
- Blocker 1: a Live record Pending while its defender is absent now finishes when the defender's saved profile already holds the debit.
  - `src/Shared/Escrow.luau`: `Store.readAbsentDebit` (optional, read only; type comment above `Store`), and the absent-defender branch in `Escrow.recover` (marks Debited from the saved entry, then credits if the raider is present). No entry or held: left as is, never voided. Stays pure.
  - `src/Server/Services/EscrowService.luau`: `storeFor.readAbsentDebit` uses `DataService.updateOffline` with write = false (offlineWrite only runs with no ActiveSession, so no lock is taken and nothing is written). `needFor` now sends any Pending record with an absent defender to the raider (was Async only), so R's server keeps retrying instead of parking.
- Should-fix 2: `wakeRaider` (EscrowService, before `Seen`) sends topic `EscrowCredit` { raidId } via `DataService.sendMessage` whenever `saveRecord` saves a record Debited and the raider is not loaded here. The listener in `EscrowService.start` validates raidId like `EscrowDebit`, clears `parked` and `retry` for the raid, and drives it. Safe twice (the record decides).
- `docs/contracts.md`: message topics (line ~90) and the recover rules (~515-521).

## Specs (tests/specs/Escrow.spec.luau, new section before the Async section)
- "the defender never loads again after a saved debit; the raider is credited"
- "a wake-up received twice credits once"
- "an absent defender with no saved entry, or a held profile, is never voided"
No existing spec changed. Total 702 passed. I put these in Escrow.spec (pure, small store) rather than the long random simulation; the simulation's store has no readAbsentDebit, so it is unchanged.

## Playtest, review 07 items 3a and 3b in one Studio server
Test sessions need testSessionsOn(); ServerStorage attributes StudioAsyncRaids and StudioEscrowPause as before.
- 3b (Live, saved debit, defender gone): load D and R test sessions, set StudioEscrowPause = savedDefender, run a Live transfer, stop at the pause. Play again with only R loaded. Expect: R's server logs nothing alarming, the record goes Pending -> Debited -> Committed within one sweep (15 s) or the 60 s rescan, D's saved entry equals R's credit. Before the fix it stayed Pending.
- 3a (Async, delivered debit): release D's test session, set StudioAsyncRaids, StudioEscrowPause = deliveredDebit, transferAsync, stop; Play with only R loaded. Expect Committed (this path is unchanged by this round, only now covered by the same play).
- Wake-up needs two servers; it cannot be shown in one (warn line "credit wake-up ... not confirmed" appears only on failure).

## Open questions / left
- Nits 4-6 untouched (void tombstone, missing-save Async record, `parked` leak).
- A Live Pending record with both parties absent now parks on the raider, not the defender; either party's load drives it.
- Real multi-server wake-up untested (deferred to the end-of-phase multiplayer test).
