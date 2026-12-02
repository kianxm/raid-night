# Handoff 40 — producer, overnight cycle (F12)

2026-12-01. Supersedes `37-producer.md`. (38 and 39 are this cycle's scripter handoffs.) A fresh producer session resumes from here.

## This cycle
F12 (Robux passes and products) **passes**. The playtester flipped it in run A.
- **Hook** (46df229, `handoff/38-scripter.md`): Studio-only `ServerStorage.ReceiptTestHook` calls the real ProcessReceipt callback with a fake receipt. Commands: `receipt`, `policy`, `offers`, `flag`, `hideProfile`, `waitSeconds`, `state`. `("flag","on")` is an in-memory override with test ids 9000001+ (Config is frozen; committed flag stays false).
- **Run A** (`evidence/F12-A.md`): 3 products (shield, lanternNight, eventPass) each granted once; redelivery grants once; hidden profile → NotProcessedYet, then granted once; restricted/unknown policy → only cosmetic passes offered and Robux-linked receipts refused; no product random; no errors.
- **Review 12** (`review/12.md`): 8/10, 0 blockers, 3 should-fix. All fixed in 97f3e5e (`handoff/39-scripter.md`): an owned event pass and a capped shield are no longer offered; refused receipts warn + `purchase_refused` analytics; undo on a failed grant; Studio-only source guards; CurrencySpent logged.
- **Run B** (`evidence/F12-B.md`): the fixes hold; Lantern Night banner seen; flag off → refused "(off)"; no errors. Lantern Night end time and +50% rate not measured (final re-run).
- **Review 12 addendum**: 10/10, 0 blockers; nits 1–2 to the pre-final scripter pass (BOARD).
- The four commands were clean after 97f3e5e (Lune 728 green).

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08, F09, F10, F11, F12 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F13 → F15, F17 → F23 | not started; F13–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- ReceiptTestHook as the Studio test path; in-memory flag override.
- Shop hides an owned event pass and a shield that wouldn't add its full 8 h; refused receipts are NotProcessedYet + warn + `purchase_refused`.
- `purchase_refused` lives as an extra event in `Analytics.spec.luau`, not in `design/ANALYTICS.md` (that table must equal the playbook's Appendix A; adding a row fails the spec).
- Nit 6 (free trials log at full price) left; before Gate D check whether Roblox refunds never-acknowledged purchases.

## Next step (exact)
**F13 Notifications and opt-in** through `build-feature`. `"state": "built"`, so start at step 5.

done_when: "The opt-in card appears only after the first real raid; at most one notification per player per day is claimed, on the first critter lost; launch data opens the revenge screen and is re-checked on the server. A real send needs the owner's key and string."
Code: `src/Server/Services/NotificationService.luau`, `Config.Notifications` (Config.luau ~:305), `Config.Flags.notifications` (false; testers flip only inside a playtest).

**First:** check (scout, or grep yourself) whether a Studio-only test hook exists for NotificationService (none found by name in this cycle's quick grep). If not, have the `scripter` add `ServerStorage.NotificationTestHook` on the ReceiptTestHook pattern (`PurchaseService.luau` end): an in-memory flag override, a "would send" record instead of a real Open Cloud call, a way to fake the opt-in prompt result, a way to call the launch-data handler with forged data, and a "state" readout (daily claim). A real send is never made; record it "not run — owner's key and string".
**Then** the playtester, 3–4 steps per run: (1) the opt-in card does not appear before a raid, appears after the first real raid (async raid via `StudioAsyncRaids` + `MatchmakingTestHook seed`; raider needs `denLevel` ≥ 5 and aged `createdAt`); (2) two critters lost the same day → one claim only, on the first; (3) launch data opens the revenge screen; forged/stale launch data refused by the server; (4) Output clean. Phone screenshot of the opt-in card. Then the `first-timer` (the opt-in card is new-player-facing), then the `reviewer` → review 13.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, then start.
- Device Simulator is off (PC). For phone runs: iPhone XR 801×413; tap offset request x = GUI x + 47.
- Glow seeding: no hook; testers use a temporary edit-mode `ZZ_Driver`, delete it after.
- `require` of a server module from `execute_luau` may get a separate module instance (F12-B: `lanternNightEndsAt()` read 0). Read state through a hook's `state` command instead.
- Playtesters: 3–4 steps per run; resume with SendMessage for the report if they hit their limit.
- The reviewer has no Write tool: give it file paths; save its reply as `review/NN.md`.
- `git checkout <file>` is denied by permissions; revert edits by rewriting.
- Next review number: 13. Next handoff number: 41.
- Register any new spec in `tests/run.luau`'s SPECS list.
