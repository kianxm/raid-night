---
name: build-feature
description: Take one feature from features.json through build, test and review with the agent team. Use when the owner says "build feature F03" or "build the next feature", and for every feature in an unattended run.
---
# Build one feature

1. Read `BOARD.md` and `features.json`. Pick the named feature, or the first with `"passes": false`. Confirm gates A and B are ticked; if not, stop and say which. Skip a feature listed under "Blocked" in `BOARD.md` unless its blocker is gone.
2. If the feature's `state` is `built`, the code already exists: skip to step 5 and build only what the playtester finds missing or broken. Otherwise delegate to `scripter` with: the feature id, `design/GDD.md`, `design/ARCH.md`, and the definition of done from `done_when`. Wait.
3. If the feature has UI, delegate to `ui-builder`; if it has world or effects work, to `world-builder`. One at a time.
4. Run the four commands in `CLAUDE.md` (tests, format, lint, type check). Commit.
5. Delegate to `playtester` with the feature id and the handoff note. If the feature changes what a new player sees, also run `first-timer`.
6. If anything failed, send the evidence file back to the builder that owns it. At most three rounds. Then write the feature and its evidence file under "Blocked" in `BOARD.md`, leave `passes` false, and go on to the next feature.
7. When the feature passes, run `reviewer` if it touched money, saved data or remotes. Save its report as `review/NN.md`.
8. Update `BOARD.md`, including the cost from `/usage`. Append any decision to `DECISIONS.md`. Commit.
9. In an unattended run, do not stop or report: start the next feature. If the owner asked for this one feature only, tell them in a few lines what was built and what the evidence shows.

Never publish, push, change prices or touch live data. Those are gate D. If a step needs an owner-only action, do everything around it, note the gap on the board, and continue.
