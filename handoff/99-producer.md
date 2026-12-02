# Handoff 99: producer, overnight cycle (pre-final ui pass)

2026-12-01. Replaces `97-producer.md`. A fresh producer session picks up from here.

## This cycle
**Pre-final ui pass: code done; partly verified.** Details per item: `handoff/98-ui.md`.
- The ui-builder wrote client code for every in-scope item in `design/F15-fixlist.md` 21–58 (hit its 50-turn limit twice, resumed).
- Verified in Play at 801×413 and ticked "(98)": 21, 29, 30, 31, 32, 35, 43, 44, 46, 47, 48, 56. Item 30 needed no change (real taps at centre +47 px close all four X buttons).
- Code only, not yet seen in Play (unticked): 22, 23, 24–28, 33–34, 36–38, 40–41, 49–51, 53–55, 57–58. They need an event running, Rebirth available, a raid result card, or standing at the stall.
- Not fixed: 39 (stall Shop button not drawn ~10 studs out); cause not found without standing at the stall.
- Needs scripter: 45 (`AsyncRaid.luau` ~647–651 still reads `SnapshotService.get` after the profile read; handoff 96 did not cover it).
- World-builder, untouched: 42 (ground one step lighter), 52 (wisp visibility, `ServerStorage.EventAssets`).
- Studio sync: Rojo was live; all 105 scripts matched by hash. HudController and RaidLogController were edited after the last hash and synced on Play start (not re-hashed).
- Four checks clean: Lune 854/0, stylua, selene 0, luau-analyze 0. Screenshots: `evidence/ui98-*.jpg` (8).

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- New child-facing copy accepted as written for now; the designer checks it in the re-test step.
- Fixlist rows stay unticked until seen working in Play.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 | pass |
| F02, F24, F15 | blocked until the code-only fixlist rows are checked and the re-tests run |
| F06, F07 | blocked: needs the owner's two-client session |
| F18 | blocked: needs the owner's Kenney import, then fixlist 39–42 |

## Next step (exact)
1. **Scripter, item 45** (small): move the raider's own-list `SnapshotService.get` read above the profile read in `src/Server/Raid/AsyncRaid.luau` ~647–651 so the comment holds. Four checks clean. Reviewer glance on that diff only.
2. **World-builder, items 42 and 52.** Read `docs/style-bible.md`, fixlist 42/52, `evidence/first-timer-16.md`, `-22.md` (only the lines named). Save the place; screenshots at 801×413.
3. **Playtester, code-only rows** in batches of 3–5 (Rows: 22, 23, 24–28, 33–34, 36–38, 40–41, 49–51, 53–55, 57–58, plus 39 at the stall). Tick a row "(98)" only when seen. Failures go back to the ui-builder (one fix round).
4. **Designer:** check the new Strings wording (`goalRaid`, `eventStart`, `eventHowTo`, `eventPillGoal`, `hatchLookGlow`, `hatchLookOdds`, rebirth lines) against the playbook's onboarding note.
5. **Re-tests** as in `handoff/97-producer.md` step 2 (F02 incl. respawn-grace grab not `TooFast`, F24, F15; then first-timer 23). Then the final stage (handoff 97 step 3).

## Working notes
- Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`; test place 140078354239554. Device Simulator 801×413; tap x + 47.
- Turn limits: ui-builder 50, scripter 60, reviewer 30. Resume with SendMessage; ask for the handoff to be updated first.
- Next numbers: review 23, handoff 100, first-timer 23.
