# Handoff 00 — retrofit to the playbook — all features

2026-11-30. Written by Claude for the producer.

## What changed
- The project moved to `~/Code/raid-night`. Local `main` = `origin/main` + `preview/phase2`
  (all Phase 2 code) + the Phase 2 ledger + one retrofit commit. Not pushed.
- The playbook's team replaced the old process: twelve agents in `.claude/agents/`, the
  `build-feature` and `ship-check` skills, `BOARD.md`, `DECISIONS.md`, `features.json`,
  `design/GDD.md`, `design/ARCH.md`, `tests/SCENARIOS.md`, `review/`, `evidence/`, `handoff/`.
- Removed: the in-repo playbook, `docs/agents.md`, the orchestrator handoff, the nine domain
  agents, the Higgsfield asset pipeline (`tools/assets`, `assets/jobs`, `assets/kit`,
  `assets/clean`) and its two specs. One test in `CritterVisuals.spec` that mirrored the removed
  files went with them.
- Archived under `docs/archive/`: progress ledger, decisions log, gate report, playtest kits,
  design summary, setup notes.
- Kept in place because code comments point at them: `docs/contracts.md`, `docs/style-bible.md`.
- No game logic changed. Only comments in six source files.

## State of the game
Built through the old Phase 2: saves, income, eggs, den, live stealing, escrow, async raids,
raid log and revenge, gear, shop, purchases, notifications, analytics, onboarding, and a UI
redesign. 649 Lune tests pass; format, lint and type check are clean. All art and sound are
placeholders. `asyncRaids`, `purchases` and `notifications` are switched off in `Config.Flags`.

## How to verify
```
lune run tests/run.luau
stylua --check src tests tools
selene src
luau-analyze src/Shared/*.luau src/Shared/Data/*.luau
```

## Open questions
All in `BOARD.md`: "The producer decides" and "Only the owner can".

## Not done
- Nothing was run in Studio during the retrofit.
- `review/01.md` did not trace the escrow state machine or the live-steal movement checks; the
  next review should.
- The Studio MCP server is declared in `.mcp.json`; Claude Code asks the owner to approve it on
  first start in this folder. The old local setting was keyed to the Downloads path.
- GitHub still has about 220 remote branches and 25 open pull requests from the old process.

## Suggested order
F01 (saves) → F16 (review fixes) → F02 (first session, with `first-timer`) → F03 to F15 in
order → F17 onward as the owner answers. Re-run all scenarios before Gate C.
