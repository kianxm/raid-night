# Handoff 37 — producer, overnight cycle (F11)

2026-12-01. Supersedes `34-producer.md`. (35 is this cycle's scripter handoff, 36 the ui-builder's.) A fresh producer session resumes from here.

## This cycle
F11 (Shop and spending Glow) **passes**. The playtester flipped it in run B.
- **Run A** (`evidence/F11-A.md`, phone 801×413): Shop, gear and Den management open. Egg (50), den upgrade (500) and smoke (1500) each deducted the server price once. Can't-afford is refused, the UI says "Need N more Glow" and Glow is unchanged. 12 bad gearIds were refused. Spam gave BuyEgg 10, UpgradeDen 20, UpgradeGear 5. Net has no price field. Glow was seeded with a temporary ZZ_Driver, because no hook grants a live player Glow.
- **Run B** (`F11-B.md`, PC): Den management and gear screens open; can't-afford refused; no game errors. `passes` flipped.
- **Review 11** (`review/11.md`): 9/10, 0 blockers, 3 should-fix.
  - Fixed in e855964 (`handoff/35-scripter.md`): UpgradeDen/UpgradeGear return `(boolean, string?)` with a server reason; `Net.Limits.UpgradeDen = 5`; contracts row added; post-debit analytics/onboarding/push in one pcall.
  - Fixed in 8b07d90 and 9fa7dab (`handoff/36-ui.md`): the Shop shows the server reason; the stale egg note is cleared; the gear refusal note is held 3 s.
- **Run C** (`F11-C.md`): the fixes hold in Studio (stale-state refusals show the right N, "Max level", "Not available right now"; UpgradeDen 5 per window); no regression.
- **Run D** (`F11-D.md`): the gear note holds ~3.1 s, then reverts.
- **Review 11 addendum**: 10/10, 0 blockers. New nits 8 and 9 go to the pre-final scripter pass (BOARD).
- No first-timer run: the Shop's layout didn't change, only the refusal note text.
- The four commands were clean at 9fa7dab (Lune 722 green). Nothing in `src/` changed after.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08, F09, F10, F11 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F12 → F15, F17 → F23 | not started; F12–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- Den/gear refusals return `(boolean, string?)`, with no new remote; `UpgradeDen` is limited to 5.
- F11 passes. No first-timer run. Review 11 nits 5, 6, 8 and 9 go to the pre-final scripter pass.

## Next step (exact)
**F12 Robux passes and products** through `build-feature`. Its state is `"state": "built"`, so start at step 5.

done_when: "With purchases on in the test game and a Studio test purchase: each product is granted once in ProcessReceipt, a receipt delivered twice grants once, a receipt before the profile loads returns NotProcessedYet and is granted later, restricted players are not offered Glow-raising products, and no product has a random outcome."
Scenarios 18, 19 and 20 (`tests/SCENARIOS.md`).

**Constraints:**
- Product ids are 0 until the owner creates them.
- `purchases` may be turned on **only inside a playtest**, never in the committed `Config.Flags`.
- No real purchase.

**First:** send the `scout` (or the playtester's first step) to find whether a Studio-only test path exists that calls the ProcessReceipt handler with a fake receipt (grep `ProcessReceipt`, `TestHook`, `Economy.processReceipt`).
- If one exists, the **playtester** runs run A with 3–5 steps:
  1. purchases on in the playtest;
  2. deliver a shield receipt twice: granted once;
  3. a receipt for a not-yet-loaded profile: `NotProcessedYet`, then granted once after load;
  4. a PolicyService-restricted stand-in: Glow-raising products not offered and never applied;
  5. read the Output.
- If no path exists, have the `scripter` add a Studio-only `ReceiptTestHook` that calls the real ProcessReceipt callback (as the GearTestHook pattern does, `src/Server/Raid/Gear.luau:~897`), then playtest.
- If a step genuinely needs a real product id (e.g. `MarketplaceService:PromptProductPurchase` in Studio needs a real id), record "not run — owner's product ids" and judge the rest. Never fake a pass.

**Then:** the `reviewer` (money: ProcessReceipt, `Economy.processReceipt` ~:437-450, the receipt service, PolicyService gating) → review 12. Run the `first-timer` only if the Robux shop section changes.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, then start.
- Device Simulator was left **off** (PC mode) after F11 run B. Turn it back on for phone runs (iPhone XR 801×413; tap offset request x = GUI x + 47).
- For PC clicks, use the button's `AbsolutePosition` centre.
- Glow seeding: no hook. Testers use a temporary edit-mode `ZZ_Driver` that sets `profile.glow` through DataService, then Collect to push. Delete it after.
- Gear hooks: `ServerStorage.GearTestHook:Invoke("level", n)`, `("switch", id|"all", "on"|"off"|"default")`.
- Async raids: ServerStorage attribute `StudioAsyncRaids` = true (Studio only).
- Memory profiles don't persist across Play. For a login check, use the test place's DataStore (`StudioMemoryProfiles` false), then set it back.
- Playtesters hit their 50-turn limit on 5-step runs. Keep them to 3–4 steps, and resume with SendMessage asking for the report.
- The reviewer has no Write tool and couldn't run git this cycle. Give it file paths, not hashes. Save its reply as `review/NN.md`.
- Next review number: 12. Next handoff number: 38.
- Check that any new spec from a scripter is registered in `tests/run.luau`'s SPECS list.
