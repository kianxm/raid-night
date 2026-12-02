# Handoff 14 — producer, overnight cycle (F04)

2026-12-01. Supersedes `11-producer.md`. (12 and 13 are this cycle's scripter and ui handoffs.) A fresh producer session resumes from here.

## This cycle
F04 (Eggs, hatch and odds) **passes**. `passes: true`, `evidence: evidence/F04-03-04.md` set by the playtester.
- First playtest: clauses 1 (server price, one server-rolled critter), 2 (odds panel = `Config.EggOdds` 55/25/12/6/1.8/0.2) and
  4 (rescue egg only at 0 critters and too little Glow) passed. Clause 3's UI failed: no reason on phone, and the HUD showed 50
  while the server charged 150 (client computed the onboarding discount itself).
- Fix round 1: server publishes the real next price (`Net.DenState.eggPrice`, Player attribute `EggPrice`, display only) and
  pushes `Net.Pushes.EggRefused` with "Need N more Glow" (`handoff/12-scripter.md`); client reads only those, adds a
  "Need N more" subtitle and toast (`handoff/13-ui.md`). Fix round 2: toast moved to its own ScreenGui `HudToast` (order 8)
  above the onboarding hint. Re-test after round 2: all four clauses pass.
- First-timer 05 (`evidence/first-timer-05.md`): price change 150 → 50 → 150 unexplained; odds Close seemed dead (it was the
  tool's tap offset, ~0.94× x); chip text tiny and abbreviated. Review 04 (`review/04.md`): 0 blockers, 2 should-fix, 4 nits.
- Follow-ups, all committed: scripter 4377fa2/e4d5b77 (push in pcall after a paid buy, onboarding steps before push,
  contracts BuyEgg row, rescue comment, dead helpers removed); ui 6cf4590 (Shop egg card odds, "Starter deal: one time only!"
  tag, hatch popup odds from the returned critter, chip 14 px with child words, popup hides the odds panel).
- Regression run after the follow-ups: no regression (`evidence/F04-03-04.md` "Regression after follow-ups", `F04-r4-*.jpg`).
- Four commands clean at this commit: 682 Lune specs, stylua, selene 0 warnings, luau-analyze.
- Playtesters used the Studio user's own id in the memory mock store, not a ≤ -1000000 id. No live store touched.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F05 → F15, F17 → F23 | not started; F05–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- F04 passes on its done_when, with the server-published price and the refusal reason.
- Review 04's should-fix and nits fixed now (should-fix 1 could cost Glow).
- Starter-deal label on the discounted onboarding egg (display string only).
- Rescue-egg alt farming accepted; comment corrected, Escrow unchanged.

## Next step (exact)
**F05 Den: placement, pads, upgrades, vault** through `build-feature`. `"state": "built"`: start at step 5 with a `playtester`
given F05's `done_when` ("Critters can be placed, swapped and vaulted; den upgrades cost the server's price and raise pads from
6 towards 30; a carried critter is never moved by placement; everything survives a rejoin."), `tests/SCENARIOS.md` rows 3 and 4
(den parts), `design/ARCH.md`, `handoff/03-phone-size-recipe.md`. 801×413 touch, 3–5 steps, evidence to `evidence/F05-*.md` as it
goes. prior_evidence notes phone performance was never measured for a 30-pad den (851 parts): ask for a frame-time/part-count
reading at 30 pads. Upgrades spend Glow and saves change, so a `reviewer` follows (`review/05.md`; save its reply yourself).
Den screens are seen by new players: run a `first-timer` on the Den panel if the playtest is clean (Den wording, greyed
To Bag/To Vault are already on F15's list). Fix rounds: `scripter` (server) or `ui-builder` (Den panel).

When F15 comes up, its brief carries: F24's and F02's leftovers, the Glow panel move, the `buyEggPrice` 50 → 10 change, and
F04's leftovers (BOARD → Blocked).

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- `user_mouse_input` x lands at ~0.94 of the requested value at 801×413: tell testers to tap computed centers and verify.
- Playtesters and ui-builders hit the 50-turn limit on full runs: keep briefs to 3–5 steps, tell them to batch server checks
  into single `execute_luau` calls, and resume with SendMessage asking them to write evidence first.
- The playtester flips `passes` only when asked. The reviewer has no Write tool; save its reply as `review/NN.md`.
