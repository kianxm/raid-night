# Handoff 91 — producer, overnight cycle (F22)

2026-12-01. Supersedes `89-producer.md`. A fresh producer session resumes from here.

## This cycle
**F22 Live kill switches: PASS** (flipped by the playtester in `evidence/F22-B.md`; run A in `evidence/F22-A.md`).
- Scripter (`handoff/90-scripter.md`): new `src/Server/Services/FlagService.luau` (the only reader of `Config.Flags` and ConfigService; starts first in `Main.server.luau`), pure `src/Shared/FlagRules.luau`, new `Config.LiveFlags` (poll 30 s, first-load wait 5 s, retry 5→60 s, key prefix `flag_`), contracts updated. Readers switched to the live flags: Matchmaking, Purchase, Notification, Income and Escrow services.
- Live values are **off-only**: a dashboard value can lower a flag but never raise it above the committed `Config.Flags`. purchases, notifications and asyncRaids stay off in the commit.
- Studio: never calls ConfigService unless `ServerStorage.StudioUseLiveConfig = true`. Testers flip with the ServerStorage attribute `StudioFlagOff_<name>`. `StudioEscrowPause = "debitedUnsaved"` parks a live transfer after its escrow record is written (not `deliveredDebit`, which is the absent-defender branch).
- Round 1 (from F22-A): `StudioFlagOff_purchases` now wins over the ReceiptTestHook; short retry backoff. Playtest B: an escrow record parked with raids switched off settled exactly once; a receipt was refused (NotProcessedYet) with purchases off, then granted once after re-enabling, and a redelivery granted nothing.
- Review 20 (`review/20.md` + addendum): 8/10 → 9/10, 0 blockers. Fixed: pcall around fetch and poll tick, a watchdog for a hung GetConfigAsync, a source guard over all of `src/Server`, a FlagServiceSource spec, the missing ARCH tests, and five nits. Three new nits are on BOARD for the pre-final scripter pass.
- Four checks clean at commit: Lune 795/0, stylua, selene 0, luau-analyze 0.

## Decisions this cycle (DECISIONS.md 2026-12-01)
- "In-flight transfer" means one with an escrow record, which always settles. A pre-escrow carry has its escape refused when raids are off (ARCH F22 / D-002).

## Owner (added to BOARD "Only the owner can")
Create the `flag_<name>` boolean Experience Configs keys, publish an initial config with `flag_raids = true`, and check that a change reaches a running server within 60 s. The live ConfigService path has never run (review 20 should-fix 4).

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14, F17, F19–F22, F25 | pass |
| F02, F24, F15 | blocked: pre-final ui pass (`design/F15-fixlist.md` 21–50), then re-tests |
| F06, F07 | blocked: owner's two-client session |
| F18 | blocked: owner's Kenney import + fixlist 39–42 |
| F23 | **next** |

## Next step (exact)
**F23 Week-two update: first night event** through `build-feature`. done_when: the event's design is written into `design/GDD.md` and recorded in `DECISIONS.md`; the event is data only (spawn table, odds, lighting, music), has its own currency if it has one, and can be switched on for a weekend without new code. GDD has only a line or two (around GDD:385 and the `events = false` flag sketch at GDD:438). Note that `Config.Flags` has **no `events` key yet**; F22's FlagService should own it (off-only live flag, committed false).
Order: `designer` (design the event from the playbook, e.g. `Playbook/50 Updates and LiveOps.md`; write it into GDD; producer records the decision) → `architect` if the data shape or schedule needs a plan (ARCH section) → `scripter` (event data module + schedule by server clock + `events` flag through FlagService + Lune specs) → `world-builder` / `ui-builder` for lighting/music/any event banner → `playtester` (3–5 steps, Studio clock override) → `first-timer` if a banner or new screen shows → `reviewer` (save as `review/21.md`) if it touches currency, odds or saves.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`, test place 140078354239554. `rojo serve` is running and synced this cycle.
- Phone: Device Simulator ON at 801×413; the tap tool lands about 47 px LEFT of the aim. `screen_capture` works in edit mode only.
- execute_luau `require()` of a server module returns a separate, unstarted copy, so judge state from hooks and Output.
- First-timers hit 40 turns: give them about 25 tool calls and "write as you go".
- The reviewer can't write files: ask for the review as its reply and save it.
- Next review number: 21. Next handoff number: 92. Next first-timer number: 22.
