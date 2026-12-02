# Handoff 49 — producer, overnight cycle (F14)

2026-12-01. Supersedes `45-producer.md`. (46, 47, 48 are this cycle's scripter handoffs.) A fresh producer session resumes from here.

## This cycle
F14 (Analytics events) **passes**; the playtester flipped it in run E.
- Seeing events in Studio: set ServerStorage `StudioAnalyticsLog = true` before Play (prints `[Analytics] ...`); `StudioAsyncRaids = true` is needed for GetRaidTargets / the portal. New Studio-only `ServerStorage.AnalyticsTestHook:Invoke("state")` → dropped / noPlayer / openSessions.
- Runs: A onboarding + raid funnels (`evidence/F14-A.md`); B critter_placed, raid log, revenge, notifications, opt-in, purchase (`F14-B.md`); C F02-path funnel order 1→5 + Capped (`F14-C.md`); D failed (hook refused an absent defender; `F14-D.md`); E all pass (`F14-E.md`).
- Designer (`design/decisions/analytics-funnel.md`): keep the onboarding funnel order; ANALYTICS.md reworded. Rebirth is designed but unserved → **new feature F25** "Rebirth: button, confirm card and server handler" added after F17; GDD Screens line updated.
- Fix rounds (scripter): 1 daily-cap skip logs `notification_sent` result `Capped` (3d8eff2, `handoff/46-scripter.md`); 2 review 14 fixes: offline defender → logged on the raider with `attributedTo`, product enum, economy budget, nits (b9c301c, `47-scripter.md`); 3 hook accepts an absent defender id, `session_end` once via `Analytics.acceptPlayer`, AnalyticsTestHook (53ea23e, `48-scripter.md`).
- Review 14 (`review/14.md`): 7/10 with 1 blocker → addendum 9/10, 0 blockers. Remainders on the BOARD pre-final scripter list.
- The four commands are clean at HEAD (Lune 740).

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F14 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F15 (`"state": "built"`), F17, F25, F18–F23 | not started |

## Decisions this cycle
DECISIONS.md 2026-12-01: funnel order kept; F25 added for rebirth; `raided_offline` on the raider accepted; daily cap logged as `Capped`; F14 passes.

## Next step (exact)
**F15 Every screen at phone size, PC and gamepad** through `build-feature`. Its `"state"` is `"built"`, so start at step 5, but F15 carries a long list of UI fixes from earlier features: every "For F15" line under Blocked in `BOARD.md` (from F02, F24, F04, F05, F08, F09, F10, first-timer-11), plus `Config.Onboarding.buyEggPrice` 50 → 10 (with contracts/GDD/sim and a reviewer pass) and the Glow panel out of the top left.
- Suggested order: `ui-builder` with F15's done_when, `design/GDD.md` UI style section, `docs/style-bible.md`, and the "For F15" list from BOARD (split into 2–3 batches if long); scripter for buyEggPrice; then the playtester at 801×413, PC and gamepad (3–5 steps a run); then a `first-timer` run; then the reviewer (buyEggPrice touches Config → contracts).
- After F15 passes, re-test F24 and F02 (fresh first-timer runs) since their blockers fold into F15.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`.
- Rojo: the plugin was reported not connected (`handoff/43-sync.md`); in round 2 the scripter found Rojo had already written its files into Studio. Unconfirmed. Keep verifying by length + hash after every src commit; mirror byte for byte if they differ, then save_place.
- Device Simulator may be on (iPhone XR 801×413). Tap offset: request x = GUI x + 47.
- Screenshots: Studio MCP `screen_capture`, never macOS screencapture.
- A `require` of a server module from `execute_luau` gets a separate module instance; use hooks' `state` commands.
- Playtesters: 3–5 steps a run. First-timers hit 40 turns; resume with SendMessage.
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 15. Next handoff number: 50.
