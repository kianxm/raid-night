# Handoff 64 — producer, overnight cycle (F25)

2026-12-01. Supersedes `61-producer.md`. A fresh producer session resumes from here.

## This cycle
**F25 Rebirth: passes** (flipped by the playtester after run D).
- Scripter (`handoff/62-scripter.md`, rounds 1–2): `Net.Requests.Rebirth` (no args, 2 per 10 s) → `IncomeService.rebirth` → `Economy.applyRebirth`. Refuses: ineligible/repeat ("Reach den level 50 and own a Legendary first"), carried critter or this player's pending escrow step on any server ("Wait until your critters are home"; `Escrow.rebirthBlockers` + `EscrowService.hasOpenEscrow`; fails closed; 30 s refusal cache). `DenState.canRebirth` / `nextRebirthMultiplier` pushed via `DenChanged`. Analytics: `rebirth` event, Glow `Rebirth` sink, DenGlow `DenRebirth` sink. Studio-only `ServerStorage.RebirthTestHook` ("seed", "state"), memory profiles only.
- UI (`handoff/63-ui.md`, round 1): Rebirth row at the top of the Den panel with a reason line; confirm card You keep / You get / Starts over; REBORN banner with the next step (6 s or tap).
- Playtests: A (ineligible, card, lock refusal, double tap/concurrent = one rebirth, analytics once), B (rejoin on the real test-place store: rebirths 1, vault 2, x1.5; save restored and read back in C), C (round 2 regression: split sinks), D (live open-escrow refusal with F07's paused transfer, then one rebirth after Committed).
- First-timer 14: first verdict no (button gave no reason, card order/jargon, no next step) → round 1 → re-test yes. Leftover nits = pre-final ui items 36–38.
- Review 17: 9/10 → addendum 10/10, 0 blockers. Remaining nits 3, 5, A, B on the board for the pre-final scripter pass.
- Four checks clean at every commit: Lune 762, stylua, selene 0, luau-analyze 0.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F25 | pass |
| F02 | blocked: pre-final ui items 25–29; then playtester re-run + first-timer on the F02 path |
| F24 | blocked: pre-final ui items 21, 23, 30–35; then a first-timer run + playtester re-check |
| F06, F07 | blocked; owner's two-client session |
| F15 | blocked: items 21–24, then owner's 667×375 / 844×390 and real controller |
| F18 | **next** |
| F19–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: D-026 across servers (rebirthBlockers rule), split rebirth sinks, rebirth wording, F25 passes.

## Next step (exact)
**F18 World art: den, pads, traps and plaza** (build-feature; state todo; world work, new players see it → first-timer; no money/save/remote unless the kit seam changes → reviewer only if `src/Shared/WorldKit.luau` or `src/Server/Raid/Kit.luau` change contracts). done_when in `features.json`: greybox screenshot first; every kit piece in `src/Shared/WorldKit.luau` has an approved asset in `assets/LEDGER.md` following `docs/style-bible.md`; shop and next goal visible within 10 s of spawning; a 30-pad map inside note 26's mobile budget.
1. `world-builder`: greybox layout screenshot at 801×413 saved to `evidence/F18-greybox.jpg` (Studio studio_id below); list every piece id in `WorldKit.luau`. Handoff 65.
2. `asset-librarian`: for each piece id pick one CC0 kit family per scene (Kenney or Quaternius, from the creator's own site, licence CC0 that day) or a Roblox-published pack / Studio generator; fetch with `tools/fetch-kit.sh` into `assets/kits/`; propose ledger rows. The producer approves rows that meet the producer-approval rule in the instructions ("approved by producer", link, date). Find out whether any agent can import a model file into Studio; if not, list kit, file names and target piece ids under "Only the owner can" in `BOARD.md` and continue with Studio generators / Roblox packs.
3. `world-builder`: templates under `ServerStorage.WorldKit.<piece id>`, recoloured to the style-bible palette; shop and next goal in view within 10 s; part/triangle count and fps for a 30-pad map against note 26.
4. `playtester` (3–5 steps), then `first-timer` (spawn → what do I look at first?).

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554. Rojo plugin may be disconnected; agents verify by length + hash.
- Device Simulator is stuck on iPhone XR 801×413 touch. `StudioInputMode` / `StudioReduceMotion` switches as before; clear afterwards.
- `StudioMemoryProfiles` is nil (default) → Studio Play saves to the test place's DataStore. Set true only for hook-seeded runs.
- Tap offset at 801×413: request x = GUI x + 47. A `require` from `execute_luau` gets a separate module instance; temporary server Scripts share the server VM.
- The reviewer has no Write tool and a 30-turn limit: give it the exact files and a call budget; save its reply as `review/NN.md`.
- Next review number: 18. Next handoff number: 65. Next first-timer number: 15.
