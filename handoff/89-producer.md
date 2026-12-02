# Handoff 89 — producer, overnight cycle (F21)

2026-12-01. Supersedes `87-producer.md`. A fresh producer session resumes from here.

## This cycle
**F21 Sound: cues and music: PASS** (flipped by the playtester in `evidence/F21-A.md`).
- Asset-librarian added Creator Store audio rows to `assets/LEDGER.md`. The producer approved critterIdle 9112751731 (Pro Sound Effects), alarmSting 1843033986 "Oh Bleep" (APM, 34.9 s long, so the cue stops itself at 3 s via the new `Cue.maxSeconds`) and musicLoop 119326288147250 (DistroKid, 123.9 s loop).
- Ui-builder (`handoff/88-ui.md`) wired the ids and added uiClick to the last raw buttons (Rebirth dismiss, Raid log feed Open, Settings slider track on press). Every id and back-up loads in the test place.
- Playtest A: all cues match approved rows; music 0→0.7 by real slider drags; SFX slider scales one-shots; the alarm is gone by 3.07 s and the jingle ends at about 3.7 s; uiClick fires on Shop, Bag, Raid log, Settings and Den. No Output errors.
- Skipped on purpose: first-timer (nothing visible changed) and reviewer (no saves, remotes or money touched).
- Four checks clean at commit: Lune 774, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md 2026-12-01)
Three audio approvals by the producer, which reverses the 2026-11-30 hold on the DistroKid loop because the producer rule covers the Creator Store audio tab. Each is one id and the owner may swap it.

## Left from F21 (not blocking)
- The Rebirth celebration dismiss and the feed-box "Open" press sounds were checked in code only. Re-check them in the final scenario run (scenario 27).
- `rbxassetid://203785492 Asset type does not match` appears three times in Output. Nothing in the tree or `src/` references it (an older note says "not from our code"), so it can be ignored.
- The playtest loaded profile 11086525754 (the Studio user's id) from the **test place's** store, because `StudioMemoryProfiles` is off by default. Nothing was written beyond the normal session save. This happened in earlier cycles too. The final run should set `StudioMemoryProfiles` or use a test id.
- Owner: ear-check (added to BOARD "Only the owner can").

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19, F20, F21, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–50), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import + fixlist 39–42 |
| F22 | **next** |
| F23 | not started |

## Next step (exact)
**F22 Live kill switches** through `build-feature`. Read its `done_when` in `features.json`. Order: `scripter` (with `design/GDD.md`, `design/ARCH.md`, this handoff, and the definition of done) → `ui-builder` only if a player-facing message is needed → `playtester` (3–5 steps) → `reviewer` (kill switches touch remotes and money, so the review is needed; save it as `review/20.md`). Config key changes update `docs/contracts.md` in the same commit.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554. Rojo synced this cycle.
- Phone: Device Simulator ON at 801×413; the tap tool lands about 47 px LEFT of the aim. `screen_capture` works in edit mode only.
- First-timers hit 40 turns: give them about 25 tool calls and "write as you go".
- `StudioMemoryProfiles` is nil by default.
- The reviewer can't write files: ask for the review as its reply and save it.
- Next review number: 20. Next handoff number: 90. Next first-timer number: 22.
