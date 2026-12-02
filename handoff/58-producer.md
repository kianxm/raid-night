# Handoff 58 — producer, overnight cycle (F02 re-test)

2026-12-01. Supersedes `57-producer.md`. A fresh producer session resumes from here.

## This cycle
F02 (First session: join to first steal) re-tested after F15's build. **Still blocked**, `passes` false (its three fix rounds were used earlier).
- Playtest r5 (`evidence/F02-r5.md`, `F02-r5-*.jpg`, 801×413 touch, empty mock profile): every step passes. Free egg hatched ~8.7 s after spawn (client clock; tool latency dominates), 0 s idle after the first Collect (price 10), hint never stale, steal-hold bar, carry home, FIRST STEAL card, Lockdown shown, Bag wording consistent, no game errors (only the known ContentId 203785492 warnings).
- First-timer 12 (`evidence/first-timer-12.md`, `first-timer-12-*.jpg`): 0 blocked steps, verdict "each next step is obvious": **no**. Guesses: "Hold Steal" hint vs "Grab / Hold to grab" button; "Glowing den 60" with no unit; all hints vanish after the Raid Log and Lockdown tips (no next goal); Buy Egg "Need 150 more" → "10 Glow" → "Need 143 more" unexplained; "Need N more" without "Glow"; Grab/Lockdown card slightly overlaps the Odds chip.
- These are items 25–29 in `design/F15-fixlist.md` under "Pre-final ui pass", with F15's Bug A/B/C and review 15 (items 21–24). No code changed this cycle.
- Four commands clean at this commit (Lune 754, stylua, selene 0, luau-analyze 0); no `src/` change since 57.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14 | pass |
| F02 | blocked: wording items 25–29; then playtester re-run + first-timer 13 |
| F06, F07 | blocked; owner's two-client session |
| F15 | blocked: items 21–24, then owner's 667×375 / 844×390 and real controller |
| F24 | blocked; its first-timer-04 items fixed in F15's build → fresh first-timer run **next** |
| F17, F25, F18–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: F02 stays blocked after the re-test; its wording fixes join the pre-final ui pass.

## Next step (exact)
**F24 UI visual style redo: fresh first-timer run** (build-feature from step 5; state todo but the code exists from `handoff/09-ui.md` and F15's batches). Its only unmet done_when is "the first-timer report says every screen reads clearly".
- `first-timer` → `evidence/first-timer-13.md`: 801×413 touch, fresh test profile, open every screen once (HUD, Shop, Critters/Bag, Den, Raid portal, Raid Log, Settings, Odds, hatch popup) and say per screen whether it reads clearly; check the first-timer-04 points (close glyph X, More pill, Den words, greyed To Bag/To Vault, empty portal next step, gear descriptions, Settings reachable). Read only handoff 58's working notes. Max 15-line reply.
- If it reads clearly everywhere: `playtester` re-checks F24's done_when against `evidence/F24-after.md` + first-timer 13 and may flip `passes`. If not: F24 has used its three rounds → stays blocked; add the items to "Pre-final ui pass" in `design/F15-fixlist.md`. Then F17 next cycle.
- Note the F02 first-timer run is numbered 12; F24's run will be 13, so F02's later re-run becomes 14.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo live; agents verify by length + hash.
- Device Simulator is stuck on iPhone XR 801×413 touch. For PC/gamepad set ReplicatedStorage `StudioInputMode = "PC"`/`"Gamepad"` before Play; `StudioReduceMotion = true` flips Reduce Motion live. Clear both afterwards.
- Tap offset at 801×413: request x = GUI x + 47. Tools can't send gamepad input.
- A `require` from `execute_luau` gets a separate module instance; drive through UI, input and Studio attributes.
- Keep agent runs to 3–5 steps; resume turn-limited agents with SendMessage.
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 16. Next handoff number: 59. Next first-timer number: 13.
