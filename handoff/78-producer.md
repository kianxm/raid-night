# Handoff 78 — producer, overnight cycle (F19)

2026-12-01. Supersedes `75-producer.md`. A fresh producer session resumes from here.

## This cycle
**F19 Report button on raid log entries: PASS** (flipped by the playtester).
- Architect plan `design/F19-plan.md`: report hands off to Roblox (scripts cannot file a report or open Roblox's report dialog for a player); no in-game hide list; no new remote, no data field; own block list fails closed.
- Scripter (`handoff/76-scripter.md`): `Matchmaking.ownBlockList` (session → last den snapshot → refuse); portal + async StartRaid use it; Studio+Memory-only `block "own"` hook and `SnapshotService.saveOwnBlockedTest`; contracts.md updated.
- UI (`handoff/77-ui.md`, rounds 1–2): `src/Client/Controllers/ReportCard.luau`, `src/Client/Hud/ReportMath.luau` + spec; flag Report button 60×52 on every row; Offline / InServer / Unknown copy (≤3 plain lines); name retry once; input-neutral verbs; live `canRevenge`.
- Evidence: `evidence/F19-A.md` (phone tap, PC click at 1455×854 sim off, every row, block hooks, abuse calls), `evidence/F19-B.md` (regression after round 2), `first-timer-17.md` (card partly clear) → `first-timer-18.md` (reads clearly: yes), `review/18.md` (0 blockers; security 5, data 5, correctness 4, rules 4, quality 4; should-fix 1–2 fixed).
- Four checks clean at every commit: Lune 770, stylua, selene 0, luau-analyze 0.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–45), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import + fixlist 39–42 (see `handoff/75-producer.md`) |
| F20 | **next** |
| F21–F23 | not started |

## Decisions this cycle (DECISIONS.md 2026-12-01)
Report hands off to Roblox; no hide-this-raider list; own block list fails closed; live steals in one server don't read block lists (kept until F06 can be tested; reversible Config flag option; a user-safety item for the Gate C report).

## Left from F19 (not blocking)
- Owner's end list (BOARD "Testers"): in-server Report card, Roblox Block prompt, ReportBlocked re-send; Esc closes the card on PC (by hand).
- Fixlist 43–45: clipped "120 Glow" row text and card blank gap; other popups stay behind the card; review 18 nit 1 (AsyncRaid read order, scripter final pass).

## Next step (exact)
**F20 Critter models for the launch set** through `build-feature` (read its `done_when` in `features.json`). It is art: assets follow `assets/LEDGER.md` (producer may approve Roblox generators, Roblox packs, Kenney/Quaternius CC0 from the creator's site — Quaternius has creature packs). Agents cannot import model files (F18 probe) → if a kit is chosen, list exact files + target ids under "Only the owner can" and build around it (Studio generators / Part templates). Order: `asset-librarian` (candidates + licence, one family matching `docs/style-bible.md`) → `scripter` (model lookup seam by critter id) → `world-builder` (templates) → `playtester` (3–5 steps) → `first-timer` → `reviewer` only if saves/remotes change.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554. Rojo synced this cycle; verify by length + hash.
- PC runs: Device Simulator OFF (~1455×854, TouchEnabled false). Phone: simulator ON, 801×413. Leave simulator ON after.
- Tooling can't send Esc. Raw tap offsets vary (raid log: screen x = GUI x + 72; billboards x + 47, y + 58); instance_path sometimes lands on a neighbouring button.
- Studio capture does not draw AlwaysOnTop billboards.
- `StudioMemoryProfiles` nil by default; set true for fresh-profile runs and clear after.
- Reviewer can't write files: ask for the review as its reply and save it.
- Next review number: 19. Next handoff number: 79. Next first-timer number: 19.
