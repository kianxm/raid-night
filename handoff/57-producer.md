# Handoff 57 — producer, overnight cycle (F15)

2026-12-01. Supersedes `49-producer.md`. (50–56 are this cycle's scripter and ui handoffs.) A fresh producer session resumes from here.

## This cycle
F15 (Every screen at phone size, PC and gamepad) is **blocked** after three build batches and three fix rounds; `passes` stays false.
- Fix list: `design/F15-fixlist.md`, 20 items from every earlier "For F15" board line, all ticked (batches 1–3: 39f3199, 015a225, 78d08fb, e2e03eb; handoffs 51–53). Scripter: `Config.Onboarding.buyEggPrice` 50 → 10 (57bdc80, `handoff/50-scripter.md`; sim: second egg at 0:35, zero idle after the first Collect).
- Fix rounds: 1 Studio-only switches `StudioInputMode` / `StudioReduceMotion` (43ce963, `54-ui.md`); 2 panel keys toggle, Enter dismisses hatch, feed hides under panels (09b8901, `55-ui.md`); 3 panels measured clear of jump/thumbstick, hint hides under panels, PC badges/feed/gear bar, Shop buy pending "…" (382b998, `56-ui.md`).
- Playtests: `evidence/F15-A.md` (sim stuck on touch; Reduce Motion probe hit a separate module instance), `F15-B.md` (PC keys, R/G, Z, Reduce Motion pass), `F15-C.md` (screen sweep; jump-button overlap, hint strip), `F15-D.md` (round 3 fixes pass; raid screens, empty portal pass; bugs A–C).
- Review 15 (`review/15.md`): 9/10, 0 blockers. Should-fix 1 (den-upgrade refusal wiped) open; should-fix 2 (GDD 50-Glow line) fixed by the producer in this commit.
- The four commands are clean at HEAD (Lune 754).

## What F15 still needs (also on BOARD "Blocked")
1. Bug A: panels stack. Shop then Raid → Portal over Shop, and Shop stays open into the raid with Buy live (same with Raid Log).
2. Bug C: PC layout in a 801×413 window puts Den/Raid Log buttons, Glow pill and gear button below the screen.
3. Bug B + wording: empty-portal sentence cut at "…and check"; escape card says "Find it in Critters" with no button.
4. Review 15 should-fix 1 and two nits.
5. Owner only: 667×375 and 844×390 captures; a real controller (A/B/D-pad/R2, R2/L2 vs camera).
Items 1–4 are one ui pass before the final review; then a playtester re-checks and can flip F15 only after the owner's sizes and controller.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14 | pass |
| F02, F24 | blocked; their open items are fixed in F15's build → fresh runs next |
| F06, F07 | blocked; owner's two-client session |
| F15 | blocked (above) |
| F17, F25, F18–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: odds chip may abbreviate tier names on phone; Studio-only input/motion switches; PC key and pad map, in-portal digit shortcuts removed; F15 blocked after three rounds.

## Next step (exact)
**F02 First session: re-test** (it is the first `passes: false` feature, and its blockers were folded into F15). Run `build-feature` on F02 from step 5:
- `playtester` with F02's done_when, `evidence/F02-r4.md`, `design/F15-fixlist.md`: a fresh test profile at 801×413 touch, join → free egg → collect → buy egg (price 10) → steal → carry home, 3–5 steps, evidence `evidence/F02-r5.md`.
- then `first-timer` on the same path (`evidence/first-timer-12.md`); F02 passes only if "each next step is obvious without help".
- Per the board, a fixed-up F02 gets no extra fix rounds (three are used): if the first-timer still finds a blocking confusion, keep F02 blocked with that evidence and move on to F24 (fresh first-timer on every screen), then F17.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo was live this cycle (agents verified by length + hash).
- Device Simulator is stuck on iPhone XR 801×413 touch; agents can't turn it off. For PC or gamepad HUD, set ReplicatedStorage `StudioInputMode = "PC"`/`"Gamepad"` **before** Play; `StudioReduceMotion = true` flips Reduce Motion live. Clear both afterwards.
- Tap offset at 801×413: request x = GUI x + 47. Tools can't send gamepad input.
- A `require` from `execute_luau` gets a separate module instance; drive through UI, input and Studio attributes.
- Playtesters and ui-builders hit their 50-turn limit on most runs: resume with SendMessage; keep runs to 3–5 steps.
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 16. Next handoff number: 58. Next first-timer number: 12.
