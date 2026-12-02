# Handoff 59 — producer, overnight cycle (F24 re-test)

2026-12-01. Supersedes `58-producer.md`. A fresh producer session resumes from here.

## This cycle
F24 (UI visual style redo) re-tested with a fresh first-timer run after F15's build. **Still blocked**, `passes` false (its three fix rounds were used in `handoff/09-ui.md`).
- First-timer 13 (`evidence/first-timer-13.md`, `first-timer-13-01..16-*.jpg`, 801×413 touch, fresh profile, every screen opened): all seven first-timer-04 points fixed (X glyph, More pill, Den words, To Vault state, portal next step, gear description, Settings tap). Verdict "every screen reads clearly": **no**.
- Not clear: empty Raid portal text clipped (TextFits false; item 23) and opened over a still-open Settings (item 21); red X on Odds / Raid Log / Settings / Raid portal did not respond to tool taps (Den/Shop/Critters X did; may be a tool quirk); Den legend sits below the numbers; "Den strength" unexplained; empty Raid Log footer explains buttons not there; Odds abbreviation key heavy; "+2 Glow/s" unexplained in the hatch popup.
- Not covered by the run: raid HUD, outcome cards, revenge sheet, opt-in card (seen in earlier runs).
- New items 30–35 under "Pre-final ui pass" in `design/F15-fixlist.md`. No `src/` change this cycle; four commands not affected (last clean at 58: Lune 754, stylua, selene 0, luau-analyze 0).

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14 | pass |
| F02 | blocked: pre-final ui items 25–29; then playtester re-run + first-timer on the F02 path |
| F24 | blocked: pre-final ui items 21, 23, 30–35; then first-timer 14 + playtester re-check |
| F06, F07 | blocked; owner's two-client session |
| F15 | blocked: items 21–24, then owner's 667×375 / 844×390 and real controller |
| F17 | **next** |
| F25, F18–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: F24 stays blocked after the re-test; its items join the pre-final ui pass.

## Next step (exact)
**F17 Economy pace after Mythic eggs** (build-feature from step 2; state todo, no UI). done_when: a tuning option chosen and recorded in DECISIONS.md with its reason; `tools/sim/economy.luau` shows den level 40 and first rebirth at the chosen pace; note 21's minutes-to-afford ladder written into `design/GDD.md`.
1. `designer`: read `docs/archive/gate-report-phase2.md` (the four options), playbook `Playbook/21*` (economy note in the vault), `design/GDD.md` economy section, `src/Shared/Config.luau`, `tools/sim/economy.luau`. Pick one option the playbook supports, write the minutes-to-afford ladder into the GDD, and write the reasoning to `design/decisions/economy-pace.md`. Reversible: Config values only. Max 15-line reply.
2. `scripter`: apply the chosen Config values, make `tools/sim/economy.luau` print den level 40 and first rebirth time (rebirth itself is F25; the sim may model it), run the four commands. Contracts note if Config keys change (+ reviewer).
3. Append the decision to DECISIONS.md ("decided by producer (designer), owner may overturn"). F17 has no screen; a playtester confirms the sim output and the Config values in a short run (or the reviewer if keys changed), then flips `passes`.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo live; agents verify by length + hash.
- Device Simulator is stuck on iPhone XR 801×413 touch. For PC/gamepad set ReplicatedStorage `StudioInputMode = "PC"`/`"Gamepad"` before Play; `StudioReduceMotion = true` flips Reduce Motion live. Clear both afterwards.
- Tap offset at 801×413: request x = GUI x + 47. Tools can't send gamepad input.
- A `require` from `execute_luau` gets a separate module instance; drive through UI, input and Studio attributes.
- Keep agent runs to 3–5 steps; resume turn-limited agents with SendMessage (first-timer hit 40 turns covering 9 screens).
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 16. Next handoff number: 60. Next first-timer number: 14.
