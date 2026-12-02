# Handoff 05 — producer checkpoint

2026-11-30. Written by the producer mid-run so a fresh session can resume.

## State
- **F01 passes** (`evidence/F01-*.md`). The second server was simulated: another session's lock was
  written into the real store and this server kicked the older session with the data untouched. Two
  real servers are still owed at the end.
- **F16 passes** (`evidence/F16-*.md`, `review/02.md`). Live revenge was tested on the stand-in den
  through the real `check()`. The pass-retry fix from review 02 is in.
- **F02, fix round 1**, with the `ui-builder`: the Collect hint on PC, a carry-home prompt, the free
  egg in under 10 s, top-left and banner overlaps, and the "Label" placeholders. Round-1 evidence is
  in `evidence/F02-01.md` and `evidence/F02-02.md`. After this round, the `playtester` re-runs
  scenarios 1 and 2 at 801×413 touch, then the `first-timer` runs.
- **Decided and recorded in `DECISIONS.md`:** the F17 pace (option 1), the lockpick off, the perks,
  the GDD's proposed lines, the F23 Haunted Moon event, the F22 plan (`design/ARCH.md`), the
  stand-in rule for two-player clauses, and the phone size (iPhone XR simulator).
- **Assets:** escapeJingle and uiClick are approved. The rest of the F21 cues are proposed or
  missing (`assets/LEDGER.md`).

## Tooling facts
- Phone size: Studio's Test > Device Simulator, toggled with osascript (`handoff/03-phone-size-recipe.md`),
  gives iPhone XR at 801×413 with touch. 667×375 and 844×390 can't be chosen by an agent.
- There are no two clients ("Add Clients" is disabled).
- Playtesters hit the 50-turn limit when a scope is wide. Give each run 3 to 5 steps and ask for
  evidence to be written as they go.
- The reviewer has a 30-turn limit. Name the exact files it should read.

## Next
F02 → F03 … F15 (built: prove them) → F17 (scripter: Config values from the designer's task in
DECISIONS, run the sim) → F18–F21 (assets) → F22 (scripter, per ARCH) → F23 (scripter, per GDD)
→ re-run all scenarios → full review → Gate C report.
F06 (live stealing between two players) can't pass without two clients. Mark it blocked when it
comes up, after the stand-in parts are evidenced.
