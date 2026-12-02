# Handoff 08 — producer, session end (stopped after F02 at the owner's request)

2026-11-30. Supersedes `05-producer.md`. A fresh producer session resumes from here.

## Where things stand
| Feature | State | Evidence |
|---|---|---|
| F01 Saving and session lock | **passes** | `evidence/F01-*.md`. Second server simulated by writing another lock into the store; two real servers still owed |
| F16 Review 01 fixes | **passes** | `evidence/F16-*.md`, `review/02.md`. Live revenge tested on the stand-in den |
| F02 First session | **blocked** after 3 UI rounds | `evidence/F02-r4.md`, `evidence/first-timer-02.md`. Core path works on touch and PC; "each next step obvious" not met (see BOARD) |
| F24 UI visual style redo | todo, spec ready | `design/GDD.md` "UI visual style (F24)" |
| Everything else | not started this session | — |

Decided this session (all in `DECISIONS.md`, owner may overturn): the test place; F17 pace (option 1);
the lockpick is off; the perks; the GDD's proposed lines; the F23 Haunted Moon event; the F22 plan
(`design/ARCH.md`); the block-list cap; the pass-retry schedule; the stand-in rule for two-player
clauses; phone size = iPhone XR simulator; the F24 style; the Glow panel moves under the left stack;
two sounds approved (`assets/LEDGER.md`).

## Next, in order
1. **F24 UI restyle (ui-builder).** Before starting, a playtester captures "before" screenshots of every
   screen at 801×413 touch and at PC. Add F02's leftovers to the F24 brief:
   - after the first collect the hint must say to collect again, and must never go stale;
   - the HUD Glow and the uncollected Glow must be told apart clearly;
   - the steal-hold progress must be clearly visible;
   - a "turn around" cue when the target is behind;
   - scroll cues on Den, Shop and Settings, which clip at 801×413;
   - Bag's "3 owned" against "Nothing in your bag";
   - Options vs Settings naming;
   - plain words for "Den storage", "Pads", "+1/s" and the odds letters (the odds chip needs a legend).

   The F24 build is large. Split it into 2 or 3 ui-builder runs (tokens and HUD; panels; reward
   moments), because ui-builders hit their 50-turn limit every time this session.
2. **F02 re-test** after F24: a playtester run plus a first-timer run. This is a fresh round count.
3. **F03 → F15, then F17 → F23,** as in `features.json`. Concrete scripter tasks for F17, F22 and F23
   are in DECISIONS.md and design/ARCH.md, and in `handoff/` notes from the designer and architect
   (summarised there).
4. Re-run every scenario, run a whole-code review, and write the Gate C report.

## Working notes for the next producer
- Studio: studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, "Raid Night" (placeId 140078354239554).
  The Device Simulator is ON (toggle with osascript, `handoff/03-phone-size-recipe.md`).
  `ServerStorage.StudioMemoryProfiles` (attribute) is true.
- Pixel taps: `user_mouse_input` x = GUI AbsolutePosition.X + 47, y = AbsolutePosition.Y. Taps placed
  by instance_path land on a button's edge.
- Agents hit their turn limits: playtester 50, ui-builder 50, reviewer 30. Brief each run with 3 to 5
  steps and "write evidence as you go". When an agent stops at the limit, resume it with
  SendMessage and ask for its write-up.
- Untracked, not from this session's agents: `tools/fetch-kit.sh`, `assets/kits/`, and a `.gitignore`
  line for `assets/kits/`. Left untouched for the owner.
- Review 02, finding 3 (a live steal whose defender leaves mid-transfer is credited only when the
  raider rejoins; delayed, not lost) belongs in F07's work.
