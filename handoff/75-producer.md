# Handoff 75 — producer, overnight cycle (F18)

2026-12-01. Supersedes `64-producer.md`. A fresh producer session resumes from here.

## This cycle
**F18 World art: blocked** (three fix rounds used, and the owner's Kenney import is needed).
- Step 1 (world-builder, `handoff/65-world.md`, `evidence/F18-greybox.md`): greybox screenshots `evidence/F18-greybox.jpg`, `F18-greybox-overview.jpg`; piece table and seam rules; import probe: NO agent can import a model file; Studio generators work (procedural model too heavy).
- Step 2 (asset-librarian): Kenney Fantasy Town Kit, CC0, approved by producer in `assets/LEDGER.md`; per-piece map `assets/F18-kit-map.md`; files in `assets/kits/kenney-fantasy-town-kit/` (git-ignored).
- Scripter (`handoff/66-scripter.md`): `shop_stall` piece, one per den, `ShopPrompt`; lamp light rule held (12/16 lights).
- UI (`handoff/67-ui.md`): prompt opens Shop. World (`handoff/68-world.md`, `evidence/F18-art.md`): Part-built templates for 10 pieces + shop_stall in `ServerStorage.WorldKit` (saved place only).
- Playtest run A (`evidence/F18-A.md`): stall too small from spawn; seam placement correct; no game errors; 30-pad budget on paper only.
- Round 1 (`handoff/69-ui.md`): SHOP pill over own stall. First-timer 15: shop not in spawn view, stall prompt not drawn, world a dark void, glowing blobs.
- Round 2 (`handoff/70-scripter.md`, `71-ui.md`, `72-world.md`, `73-scripter.md`): prompt on a counter attachment, custom Shop button (drawn and opened Shop in `evidence/F18-r2b-prompt.jpg`), pill clear of the banner, readable lighting, smaller station props. First-timer 16 (`evidence/first-timer-16.md`): world mostly reads, goal + HUD Shop visible in ~2 s, den marker covers the pill, stall tap not reached.
- Round 3 (`handoff/74-ui.md`): marker slides below the pill / hides inside own den; in-den hint says "Leave your den to steal a critter" (OnboardingMath spec). The stall Shop button was NOT drawn in round 3's run (unverified, fixlist item 39).
- Four checks clean at every commit: Lune 765, stylua, selene 0, luau-analyze 0.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–42), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import (19 pieces, files in `handoff/68-world.md`) + fixlist 39–42; then playtester re-run (seconds-to-visible on a fresh profile, raw-coordinate stall tap, live 30-pad count, Shift+F2 draw calls) and first-timer |
| F19 | **next** |
| F20–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: Kenney kit approval; Part templates + owner import; shop_stall per den; lighting values; F18 blocked.

## Next step (exact)
**F19 Report button on raid log entries** through `build-feature` (read its `done_when` in `features.json`). It touches remotes → `scripter` (new remote in `Net.luau` with limits, `docs/contracts.md` same commit), then `ui-builder` (Raid Log row button), `playtester` (3–5 steps), `first-timer` (Raid Log is player-facing), `reviewer` (remote + contract change; give exact files, save as `review/18.md`).

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554 (saved cloud v18 with WorldKit templates). Rojo synced this cycle; still verify by length + hash.
- Studio capture does not draw AlwaysOnTop billboards (default ProximityPrompt UI included); use AlwaysOnTop=false for anything that must be verified by screenshot.
- In-world BillboardGui tap: raw coordinates request x = GUI x + 47, y = GUI y + 58; `instance_path` resolves billboards to 0,0.
- `StudioMemoryProfiles` nil by default (test-place store, the Studio user's id); set true for fresh-profile runs and clear after.
- First-timers and ui-builders hit their turn limits; give them ≤4 steps.
- Next review number: 18. Next handoff number: 76. Next first-timer number: 17.
