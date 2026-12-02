# Handoff 34 — producer, overnight cycle (F10)

2026-12-01. Supersedes `30-producer.md`. (31, 32 and 33 are this cycle's scripter handoffs.) A fresh producer session resumes from here.

## This cycle
F10 (Gear in raids) **passes** on one server. The playtester flipped it in run B, and it held in run C.
- **Lockpick decision applied.** The decision was recorded on 2026-11-30 but Config still had the lockpick on. It is now `Config.Gear.items.lockpick.enabled = false` (af74d4a, `handoff/31-scripter.md`).
- **Run A** (`evidence/F10-A.md`):
  - grapple, smoke and speed coil each work, and a second use is refused `Cooldown`;
  - `NotOwned` is refused;
  - bad args are refused.
  - Gap: only the lockpick switch could be flipped in a playtest.
- **Fix round 1** (92902b9, `handoff/32-scripter.md`): `GearTestHook switch <id|all> on|off|default`, Studio-only and in server memory. New module `src/Server/Raid/GearSwitches.luau`.
- **Run B** (`F10-B.md`):
  - the gear bar is on screen in the raid (`F10-B-gearbar.jpg`);
  - decoy: effect and cooldown;
  - lockpick: pass granted, cooldown, and `SwitchedOff` at the default;
  - every switch per item, and `all`;
  - UpgradeGear bad args refused;
  - a 30-call loop is rate-limited.
  - Flipped `passes`.
- **First-timer 10** (`evidence/first-timer-10.md`, partial: hit its turn limit): Shop gear has no descriptions, the names differ, and the lockpick shows in the Shop. All of it goes to F15 (BOARD).
- **Review 10** (`review/10.md`): 9/10, 0 blockers.
  - Fixed in 7c2ae14 (`handoff/33-scripter.md`): should-fix 1 (source guard spec `GearSwitchesSource.spec`), should-fix 3 (async charges fill at raid start, 0 at level 0), nit 4 (override purchase only with Memory profiles), nit 5 (the grapple skips non-colliding parts).
  - Should-fix 2 was a Studio check, done in run C.
- **Run C** (`F10-C.md`):
  - 4 honest client-aimed grapples then a grab: never `TooFast`. This closes review 06 item 6.
  - Charges at raid start are right.
  - The regression holds.
- Lune 719 green. The four commands were clean at 7c2ae14; nothing in `src/` changed after.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08, F09, F10 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F11 → F15, F17 → F23 | not started; F11–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- The lockpick is off in Config, plus Studio-only switch overrides.
- Review 10 should-fix 3: the code matches the contract.
- F10 passes on one server. The two-client gear checks are owed, and the first-timer 10 leftovers go to F15.

## Next step (exact)
**F11 Shop and spending Glow** through `build-feature`. Its state is `"state": "built"`, so start at step 5.

done_when: "Shop, gear shop and den management open at phone and PC size; every Glow purchase deducts the server's price once; can't-afford is refused with a message; the client never sends a price." Scenario 4 (`tests/SCENARIOS.md` line 14), plus the BuyEgg/UpgradeDen/UpgradeGear rows of scenarios 23–24.

**The `playtester`, run A**, at 801×413, 3–5 steps:
1. Open Shop, the gear section and den management; take phone-size screenshots.
2. With enough Glow, buy an egg, a den upgrade and a gear level. Each deducts exactly the server's price once (`EggPrice`, `Config`); record Glow before and after.
3. With too little Glow, try each one. It is refused on the server, the UI says why, and Glow is unchanged.
4. Bad args and spam on BuyEgg/UpgradeDen/UpgradeGear (≥ 2 s apart for the bad args; a loop for the spam).

Then **run B** at PC size (the same screens open; one purchase). Seeding Glow: run B in F10 found no hook grants a real player Glow. Ask the tester to find the existing Studio seeding path (DataService test hooks / the F03 evidence `evidence/F03-03-06.md`), or else send the scripter to add a Studio-only Glow grant to an existing test hook.

Known UI leftovers already listed for F15 (don't fail F11 on them unless a purchase can't be made): the More pill covers buttons, the lockpick is shown, there are no gear descriptions. If a Buy button is actually unreachable at phone size, that does fail "open at phone size": send it to the `ui-builder`.

**After that:** the `first-timer` only if the shop UI changed; then the `reviewer` (purchase paths: Economy.buyGear/buyEgg/upgradeDen, IncomeService guarded): review 11.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, then start.
- Gear in a playtest: `ServerStorage.GearTestHook:Invoke("level", n)` (global across items), `("switch", id|"all", "on"|"off"|"default")`, `("use", id)`. Set levels right after the client loads so the gear bar's startup fetch sees them.
- Async raids in a playtest: set the ServerStorage attribute `StudioAsyncRaids` = true (Studio only). Never edit `Config.Flags`.
- F09 seeding: the raider needs `denLevel` ≥ 5 and the user's `createdAt` aged, or StartRaid answers `NewPlayerProtection`.
- Memory profiles don't persist across Play. For a login check, use the test place's DataStore (`StudioMemoryProfiles` false), then set it back to true.
- Testers use a temporary edit-mode `ZZ_Driver` Script (never in `src/`) and delete it after.
- Tap offset at 801×413: request x = GUI x + 47, y unchanged.
- First-timers and reviewers hit their turn limits (40/30). Keep them to 3–4 steps and name the exact files. Resume with SendMessage asking for the report.
- The reviewer has no Write tool: save its reply as `review/NN.md`. Next review number: 11. Next handoff number: 35.
- Check that any new spec from a scripter is registered in `tests/run.luau`'s SPECS list.
