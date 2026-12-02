# Handoff 95 — producer, overnight cycle (F23)

2026-12-01. Supersedes `91-producer.md`. A fresh producer session resumes from here.

## This cycle
**F23 Week-two update: first night event — PASS** (flipped by the playtester in `evidence/F23-E.md`; runs A–D in `evidence/F23-A.md` … `F23-D.md`).
- Architect: `design/ARCH.md` "F23 — Night events (Haunted Moon)" (~298–605), decisions 1–10 accepted.
- Scripter (`handoff/92-scripter.md`): pure `src/Shared/Events.luau`, `src/Server/Services/EventService.luau`, `Config.Flags.events = false` (off-only via FlagService), `Config.Events` (Haunted Moon, window 0/0, music 1840868658), profile fields `moonShards` / `eventBuys` / `eventShardsToday` (no migration), DataService `grantEventShards` / `buyEventItem`, remotes `GetEventState` / `BuyEventItem` / `EventChanged`, raid-escape shard hook, 6 hidden `WispSpawn` markers, sim scenario `event-secret-day9`, contracts.
- UI (`handoff/93-ui.md`): event pill + panel (`src/Client/Controllers/EventController.luau`), event music in `Audio.luau`, mutation chip on the hatch popup. 3 fix rounds (pill over Hatch it!; mutation readout + portal stacking; round 3 found the "dead taps" were the tool's aim).
- World (`handoff/94-world.md`): `ServerStorage.EventAssets.Wisp_Faint/Bright/Haunted`, place v26.
- Scenarios 31–35 added by the designer; all pass except 34's revenge +8 (two-client, not run).
- First-timer 22: "every event screen reads clearly: no" → fixlist items 51–55 (not in done_when; the event ships off).
- Review 21: 8/10 → 9/10, 0 blockers. Should-fix 1 (sample-first, fail-closed wisp pickup) and 2 (lighting snapshot/restore order) fixed in 3c60e31. New nits A/B on BOARD.
- Four checks clean at the last commit: Lune 847/0, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md 2026-12-01)
- ARCH F23 decisions 1–10 (wisp markers in code, Mew placeholder, capped player doesn't consume a wisp, instant lighting, rate limits, bought critters normal, dates/flag set by owner).
- Midnight Mew 12,000 → 4,000 Glow/s (sim: day 11.4 → 12.3; floor 12); Secret range now {3001, inf}; the GDD's EV rule gates on the rate, not the price.
- Event music 1840868658 approved (APM Creator Store audio; owner ear-check).

## Owner (on BOARD "Only the owner can")
Set the Haunted Moon window and `Flags.events = true` at the week-two publish, create `flag_events`, ear-check the track, re-run the event sim before the window.

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19–F23, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–55), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import + fixlist 39–42 |

## Next step (exact)
Every feature now passes or is blocked. Before the final stage, run the work that unblocks F02/F24/F15:
1. **Pre-final scripter pass** (one `scripter` session): every "Before the final review (scripter pass …)" line in BOARD "Blocked" (reviews 03, 06, 07, 08, 09, 11, 12, 13, 14, 17, 20, 21 nits). Give it that list and `docs/contracts.md`; four checks clean; handoff `96-scripter.md`.
2. **Pre-final ui pass** (`ui-builder`, possibly 2 sessions): `design/F15-fixlist.md` items 21–55 (world items 42, 52 to `world-builder`).
3. Re-tests: playtester for F02 (scenarios 1–2), F24, F15 (scenario list in their BOARD entries), then first-timer 23 on the F02 path. A pass flips them; a fail leaves them blocked (their 3 rounds are used).
4. Then the final stage: re-run `tests/SCENARIOS.md` in batches through the `playtester`, one full `reviewer` pass (save as `review/22.md`), Gate C report `handoff/NN-gate-c.md`.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554, place v26. Rojo synced this cycle (verified by hash).
- Phone: Device Simulator 801×413; tap tool lands ~47 px LEFT (add +47 to x); instance_path clicks sometimes fire no input; Play screenshots work now. The hatch popup scrim swallows taps until "Nice!".
- Force the event in Play: ServerStorage `StudioEvents = true`, `StudioEventOpen = "haunted_moon_1"` (set `StudioEventNow` first if used); `EventTestHook:Invoke("grant", userId, n)`.
- Agents hit turn limits often: resume them with SendMessage rather than re-spawning.
- Next review number: 22. Next handoff number: 96. Next first-timer number: 23.
