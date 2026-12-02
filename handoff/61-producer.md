# Handoff 61 — producer, overnight cycle (F17)

2026-12-01. Supersedes `59-producer.md`. A fresh producer session resumes from here.

## This cycle
**F17 Economy pace after Mythic eggs: passes** (flipped by the playtester, `evidence/F17-A.md`).
- Designer chose option 1 from `docs/archive/gate-report-phase2.md` (already the 2026-11-30 decision; Config had not been changed). Reasoning, targets and sim spec: `design/decisions/economy-pace.md`. GDD has the minutes-to-afford ladder and a play-time ladder.
- Scripter (`handoff/60-scripter.md`): Config eggPriceBase 150 → 400, eggPriceGrowth 1.32 → 1.26, smoke 1500 → 2100, decoy 2000 → 2400; buyEggPrice stays 10. `docs/contracts.md:863-864` updated. `tools/sim/economy.luau` prints a Pace check: den level 40 median day 4.9 (3.5 h), first rebirth eligible day 24.7 (17.9 h), 60/60 within 120 days, 0 stuck — both PASS.
- Playtest A: Config synced by checksum; Shop shows 400 / 2.1K / 2.4K; onboarding buy 10 then 400; one buy deducted 400 once; no game errors.
- Review 16: 10/10, 0 blockers. Should-fix 1 (onboarding sim baseline) and both sim nits fixed (tools only). Should-fix 2 is review 15's den-upgrade refusal wipe, already on the pre-final ui pass.
- Four checks clean: Lune 754, stylua, selene 0, luau-analyze 0.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17 | pass |
| F02 | blocked: pre-final ui items 25–29; then playtester re-run + first-timer on the F02 path |
| F24 | blocked: pre-final ui items 21, 23, 30–35; then first-timer 14 + playtester re-check |
| F06, F07 | blocked; owner's two-client session |
| F15 | blocked: items 21–24, then owner's 667×375 / 844×390 and real controller |
| F25 | **next** |
| F18–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: F17 applied (values, sim result; `rebirthMinTier = "Epic"` is the lever if rebirth feels late).

## Next step (exact)
**F25 Rebirth** (build-feature from step 2; state todo; has UI, touches saved data and a remote → reviewer required). done_when in `features.json`.
1. `scripter`: read `design/GDD.md` (rebirth), `design/ARCH.md`, `docs/contracts.md`, `design/decisions/analytics-funnel.md`, the Economy.canRebirth/applyRebirth specs. Add a `Rebirth` remote in `Net.luau` with limits (contracts row + reviewer), a server handler going through DataService and `Economy.applyRebirth`, refused while any critter is carried or in open escrow (D-026), ineligible or repeated; publish eligibility to the client; log the `rebirth` event and the Rebirth Glow sink once. Note: under F17 pacing, rebirth eligibility is day ~25 — testers need a Studio-only way to seed den level 50 + a Legendary (follow the existing Studio-only test-hook pattern, e.g. `ReceiptTestHook`). Four checks; handoff 62-scripter.
2. `ui-builder`: Rebirth button (only when eligible) and confirm card listing what resets and what is kept, at phone size 801×413, Reduce Motion honoured. Handoff 63-ui.
3. `playtester` (3–5 steps per run): eligible/ineligible, confirm once, double-tap, carried-critter refusal, multiplier + extra vault slot survive rejoin, analytics log once. Then `first-timer` on the button and card. Then `reviewer` → `review/17.md`.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo live; agents verify by length + hash.
- Device Simulator is stuck on iPhone XR 801×413 touch. `StudioInputMode` / `StudioReduceMotion` switches as before; clear afterwards.
- Tap offset at 801×413: request x = GUI x + 47. A `require` from `execute_luau` gets a separate module instance.
- Glow seeding: testers use a temporary server Script and remove it after Stop.
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 17. Next handoff number: 62. Next first-timer number: 14.
