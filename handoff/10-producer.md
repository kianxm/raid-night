# Handoff 10 — producer, overnight cycle (F24)

2026-12-01. Supersedes `08-producer.md`. A fresh producer session resumes from here.

## This cycle
F24 (UI visual style redo) was taken through build-feature and ends **blocked** after three fix rounds.
- Recovered an interrupted ui-builder run (commit 6327519: tokens and HUD), then built the panels (b75b6f8)
  and the reward moments (78ed4a2). Fix rounds 1–3: a5f3489, e21203b, 595bffa. Builder notes: `handoff/09-ui.md`.
- Evidence: `evidence/F24-after.md` runs A–E (with `F24-after-*.jpg`), `evidence/first-timer-03.md`,
  `evidence/first-timer-04.md`. Before shots: `evidence/F24-before.md`.
- Met: tokens; left stack with Glow under it; chunky buttons; white stroked text; ribbon and red X on every panel;
  hatch reveal showing the roll's odds; first-steal ribbon clear of both button columns (geometry, run E; no live
  screenshot, since it fades before a capture lands); steal-hold bar always resets (run D); scroll cues; text scans
  0 bad at 801×413; Reduce Motion (run C); no unapproved images; no game errors (only the known 3× ContentId
  203785492 warning).
- Not met: "the first-timer report says every screen reads clearly". first-timer-04 says Critters/Bag shows
  "1 owned · Vault 0/1" above "Nothing in your bag". The full leftover list is on BOARD under Blocked.
- No reviewer: client UI only.

## Features
| Feature | State |
|---|---|
| F01, F16 | pass |
| F02 | blocked; re-test after F15 (most of its leftovers fixed by F24, per first-timer-03) |
| F24 | blocked; re-test (fresh first-timer run) after F15 |
| F03 → F15, F17 → F23 | not started this cycle; F03–F15 are `"state": "built"` |

## Decisions this cycle (DECISIONS.md, 2026-12-01)
- F24 blocked; its leftovers go into F15's build brief; F24 and F02 re-test after F15.
- F24 needs no reviewer pass.

## Next step (exact)
**F03 Glow income and collect** through `build-feature`. It is `"state": "built"`, so start at step 5: a `playtester`
with F03's `done_when` from `features.json`, the F03 scenarios in `tests/SCENARIOS.md`, and `design/ARCH.md`. Use
801×413 touch (`handoff/03-phone-size-recipe.md`) and give it 3 to 5 steps. Fix rounds go to the `scripter` (server)
or the `ui-builder` (HUD).
Note: first-timer-03 found about 40 s of idle waiting after the first Collect (+1 Glow/s). That is F03 or F17
economy pace; if F03's playtest confirms it, send it to the designer with note 20/21.

When F15 comes up, its brief must carry F24's and F02's leftovers (BOARD → Blocked).

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`. Rojo syncs only in edit mode: stop play, wait ~5 s, start.
- The mouse tool lands at (x−47, y+58) relative to a GUI's AbsolutePosition. Some buttons only respond to pixel taps,
  some only to instance_path taps. The Settings gear sits in the topbar inset (AbsolutePosition y −56); a pixel tap
  near (809, −29) opened it.
- One-time moments (first steal) fade in about 3 s, which is shorter than screenshot latency; log geometry by script.
- Playtesters and first-timers hit their turn limits on most runs: brief 3 steps, ask for evidence after each step,
  and resume with SendMessage for the write-up.
