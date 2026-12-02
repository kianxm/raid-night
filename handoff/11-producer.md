# Handoff 11 — producer, overnight cycle (F03)

2026-12-01. Supersedes `10-producer.md`. A fresh producer session resumes from here.

## This cycle
F03 (Glow income and collect) was `"state": "built"`, so it went straight to the playtester. It **passes**.
- Evidence: `evidence/F03-03-06.md` (+ `F03-hud-phone-801x413.jpg`). 680 Lune specs green. Accrual = rate × elapsed at
  three server timestamps, stops at cap 57600; collect banked 106 then 0; 11 forged Collect payloads, a 60-call flood
  and 12 bad payloads on PlaceCritter/UpgradeDen/UpgradeGear/BuyEgg refused; offline 3600 s and 100 h on a real
  DataStore save/release/load with test id -1000777 (timestamp moved back), banked Glow kept. No game errors.
- Gap, accepted: no real client rejoined after an offline gap at phone size (F01-05 covers a real-client rejoin).
  Re-check in the final run's scenario 6.
- `passes: true` and `evidence` set by the playtester. Reviewer: `review/03.md` — 0 blockers, 0 should-fix, 4 nits.
- Designer on the first-collect idle wait: `Config.Onboarding.buyEggPrice` 50 → 10 (`design/decisions/first-collect-wait.md`).
  Not applied yet; it goes into F15's build.
- Test store keys Player_-1000777 and Player_-1000003 remain (test place only).

## Features
| Feature | State |
|---|---|
| F01, F16, F03 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F04 → F15, F17 → F23 | not started; F04–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- F03 passes on the save-path rejoin plus F01-05; real-client offline rejoin re-checked at the end.
- Review 03's four nits go to one scripter pass before the final review.
- `buyEggPrice` 50 → 10, applied in F15's build with contracts/GDD/sim updates and a reviewer pass.

## Next step (exact)
**F04 Eggs, hatch and odds** through `build-feature`. It is `"state": "built"`: start at step 5 with a `playtester` given
F04's `done_when` from `features.json`, the F04 scenarios in `tests/SCENARIOS.md` (3 and 4), `design/ARCH.md`, and
`handoff/03-phone-size-recipe.md`. 801×413 touch, 3–5 steps, evidence written as it goes. F04 shows odds and a hatch
to new players, so also run a `first-timer` on the egg/hatch screens if the playtest is clean. It touches currency and
luck rolls, so a `reviewer` pass follows (next file `review/04.md`; the reviewer cannot write files, so save its reply).
Fix rounds: `scripter` (server) or `ui-builder` (hatch/odds UI).

When F15 comes up, its brief carries: F24's and F02's leftovers (BOARD → Blocked), the Glow panel move, and the
`buyEggPrice` change.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- The playtester flips `passes` only when asked: after accepting its verdict, SendMessage it to set `passes` and `evidence`.
- The reviewer has no Write tool; save its reply as `review/NN.md`.
- See `handoff/10-producer.md` "Working notes" for the mouse-offset and one-time-moment tips.
