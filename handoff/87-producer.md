# Handoff 87 — producer, overnight cycle (F20)

2026-12-01. Supersedes `78-producer.md`. A fresh producer session resumes from here.

## This cycle
**F20 Critter models for the launch set: PASS** (flipped by the playtester in `evidence/F20-A.md`, held in `F20-B.md`).
- World-builder batches: `handoff/81-world.md` (8 Commons), `handoff/82-world.md` (pebble_toad, reworded as "stone frog" to get past moderation, + 9 Uncommons; the dusk_mouse kit rotation was fixed). All 19 Common and Uncommon models are in `src/Shared/Data/CritterModels.luau`, and the ledger rows are approved by the producer.
- Review 19 (`review/19.md`): 0 blockers; security 5, data 5, correctness 4, rules 5, quality 4. Should-fix 1–3 and nits fixed in round 1 (`handoff/83-scripter.md`).
- First-timer 19: the critters did not read. Round 1: `handoff/83-scripter.md` (fitFactor 1.6, `ReplicatedStorage.CritterTemplates`) and `handoff/84-ui.md` (`CritterViewport` in the reveal, Bag and den cards; nearest-only tag). First-timer 20: the reveal read clearly, the den did not. Round 2: `handoff/85-scripter.md` (fitFactor 2.05, moonlight fill PointLight per mesh critter) and `handoff/86-ui.md` (210×56 stroked tag). First-timer 21: **reads clearly, yes**.
- Four checks clean at the last commit: Lune 774, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md 2026-12-01)
Ledger approvals for the 18 generated models; pebble_toad reworded; known weak models kept (snail, moth, blinkbug, wick_cat); round 1 (bigger meshes, real model in UI); round 2 (fitFactor up to a 1-stud gap, fill light, bigger tag; Bag/wording items moved to the fixlist).

## Left from F20 (not blocking)
- Fixlist 46–50 in `design/F15-fixlist.md` (Bag empty for a placed critter, Den wording, small portraits, tag vs SHOP sign / HUD, dim critters on dark ground, reveal framing).
- Pre-final review: light count in a full den (fill light + tier light per critter vs the F18 budget of 16); Rare+ will need a per-tier fitFactor.
- Owner: check that the generated ids load in the published game (BOARD "Only the owner can").

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19, F20, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–50), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import + fixlist 39–42 |
| F21 | **next** |
| F22, F23 | not started |

## Next step (exact)
**F21 Sound: cues and music** through `build-feature` (`done_when` in `features.json`: every cue in `src/Client/Sound/Audio.luau` has an approved Creator Store or CC0 sound in `assets/LEDGER.md`, including the den-breach alarm and the escape jingle; every button has a press sound; music and SFX sliders work). Order: `asset-librarian` (candidate per cue from the Creator Store audio tab, which the producer may approve; record ids and licence; no uploads) → `scripter`/`ui-builder` (wire ids, button press sound, sliders) → `playtester` (3–5 steps) → `first-timer` → `reviewer` only if saves/remotes change (slider settings may touch saves: check).

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554 (saved version ≥ 23). Rojo synced this cycle; verify by length.
- Phone: Device Simulator ON at 801×413; the tap tool lands about 47 px LEFT of the aim. Captures from screen_capture come out 1208×558 at times.
- First-timers hit 40 turns: give them about 25 tool calls and "write as you go".
- `StudioMemoryProfiles` is nil by default.
- Reviewer can't write files: ask for the review as its reply and save it.
- Next review number: 20. Next handoff number: 88. Next first-timer number: 22.
