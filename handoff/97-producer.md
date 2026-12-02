# Handoff 97: producer, overnight cycle (pre-final scripter pass)

2026-12-01. Replaces `95-producer.md`. A fresh producer session picks up from here.

## This cycle
**Pre-final scripter pass: done.**
- The scripter fixed about 40 queued reviewer nits from reviews 03 to 21. The table is in `handoff/96-scripter.md`.
- Reviewer: `review/22.md` (8/10, 0 blockers, 2 should-fix, 5 nits). All seven items are fixed; see "Review 22 fixes" in handoff 96.
- Four checks are clean: Lune 852/0, stylua, selene 0, luau-analyze 0.
- Server code only; nothing was run in Studio this cycle. Studio has not been re-synced with these files (the Rojo plugin is not connected). The next agent that plays must mirror `src/` into Studio and check it by hash (`handoff/43-sync.md`).
- **Commits:**
  - 57e3d5f: the scripter pass.
  - This cycle's last commit: review 22, its fixes, the board, decisions and this handoff.

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- **Analytics budget:** events 10/min and economy 10/min (was 15 and 5). A spec ties economy to auto-collect.
- **New StartRaid refusal `Busy`:** for a revenge token that is still settling. The client string is fixlist item 56.
- **Rebirth busy text:** "Checking your den, try again in a moment".
- **Left for after launch:** review 07 nits 4/5, 13 nit 6, 08 nit 6 and 03 nit 2.
- **MoveWatch fails closed:** an unplaced root is refused fast moves until placement. A playtest must confirm it.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 | pass |
| F02, F24, F15 | blocked until the pre-final ui pass (`design/F15-fixlist.md` 21–58) and re-tests |
| F06, F07 | blocked: needs the owner's two-client session |
| F18 | blocked: needs the owner's Kenney import, then fixlist 39–42 |

## Next step (exact)
1. **Pre-final ui pass.**
   - Agent: `ui-builder`, likely 2 sessions.
   - Scope: open items 21–58 in `design/F15-fixlist.md`. World items 42 and 52 go to `world-builder` afterwards.
   - Before playing, mirror all of `src/` into Studio and verify by hash.
   - Ask for handoff `98-ui.md` with a row per item, and screenshots at 801×413.
2. **Re-tests.**
   - Run the `playtester` on F02 (scenarios 1–2, including one steal), F24 and F15. The scenario lists are in their BOARD "Blocked" entries.
   - Add one check to the F02 run: respawn, wait out the grace, then grab. It must not be refused with `TooFast`. This checks review 22 nit 1.
   - Then run `first-timer` 23 on the F02 path.
   - A pass flips `passes`. A fail leaves the feature blocked, because its 3 fix rounds are used up.
3. **Final stage.**
   - Re-run `tests/SCENARIOS.md` in batches through the `playtester`, 3–5 steps per run.
   - Count lights in a full den: the F20 and F23 lines on the board.
   - Do one full `reviewer` pass and save it as `review/23.md`. It must read FlagService, EventService, PurchaseService, MatchmakingService and NotificationService; review 22 skipped them.
   - Write the Gate C report as `handoff/NN-gate-c.md`.

## Working notes
- **Studio:**
  - Studio id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Test place 140078354239554, place v26.
  - Phone size: Device Simulator at 801×413. The tap tool lands about 47 px to the left, so add 47 to x.
- **Agents hit their turn limits often:** scripter 60, reviewer 30. Resume them with SendMessage. The reviewer has no Write tool, so the producer saves its text.
- **Next numbers:** review 23, handoff 98, first-timer 23.
