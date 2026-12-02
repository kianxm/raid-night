# Handoff 45 — producer, overnight cycle (F13)

2026-12-01. Supersedes `40-producer.md`. (41 scripter, 42 ui, 43 sync, 44 ui are this cycle's.) A fresh producer session resumes from here.

## This cycle
F13 (Notifications and opt-in) **passes**. The playtester flipped it in run B; run C re-confirmed it after the fixes.
- **Hook** (56cf7ea, `handoff/41-scripter.md`): Studio-only `ServerStorage.NotificationTestHook`. Commands: `flag`, `optInResult`, `launchData`, `state`, `resetDay`, `reset`, `successfulRaid`, `loss`. While the override is on: memory store only, and a would-send record instead of HTTP.
- **Gap found and built:** nothing acted on launch data. The server re-checks it on join and sends the new push `Net.Pushes.OpenRevenge` (1605e1f). The client opens the Raid Log on that row (1e1c287).
- **Studio sync:** the Rojo plugin is not connected. Scripts are mirrored byte-exact and verified by hash (`handoff/43-sync.md`); this is on the board for the owner.
- **Runs:**
  - A (`evidence/F13-A.md`): card only after the first real raid; "Not now"; no card on raid 2; daily cap.
  - B (`F13-B.md`): launch data valid / forged / stale / other player's / malformed / flag off.
  - C (`F13-C.md`): regression after the fixes, including an overlapping-loss queue.
- **First-timer 11** (`evidence/first-timer-11.md`): the card was over the raid result, large, with a tiny footer. Fixed in 9a27884 (`handoff/44-ui.md`). Its non-F13 points (wrong-way "Turn around" cue, Lockdown tooltip over the portal title, "Revenge" label on a fresh profile's only den, crowded raid HUD, Collect past 20K with no prompt) go to F15.
- **Review 13** (`review/13.md`): 9/10, 0 blockers. Should-fix 1–2 and nits 4, 5, 9 fixed (890c3bf). The addendum is still 9/10. Should-fix 3 remainder and new nits A–C go to the pre-final scripter pass (BOARD).
- The four commands are clean at HEAD (Lune 734).

## Features
| Feature | State |
|---|---|
| F01, F16, F03, F04, F05, F08–F13 | pass |
| F02, F24 | blocked; re-test after F15 (fresh first-timer runs) |
| F06, F07 | blocked; owner's two-client session |
| F14, F15 (`"state": "built"`), F17–F23 | not started |

## Decisions this cycle
See DECISIONS.md, 2026-12-01: NotificationTestHook; launch data → OpenRevenge push; the byte-exact mirror as the Studio sync stopgap; opt-in card timing and copy; `optin_result.accepted` as an upper bound; F13 passes.

## Next step (exact)
**F14 Analytics events** through `build-feature`. Its `"state"` is `"built"`, so start at step 5: playtester with the F14 done_when from features.json.
- First, check (grep `src/Server/Services/AnalyticsService.luau`) whether Studio can see events, for example a Studio-only recorder or `state` readout. Run C could not see `notification_join` because Analytics prints nothing in Studio.
- If there is no way to see them, have the `scripter` add a Studio-only `AnalyticsTestHook` on the same pattern: an in-memory ring buffer of recent events and a `state` readout, with nothing sent anywhere new.
- Then the playtester, 3–4 steps per run, checks the events against `design/ANALYTICS.md`.
- Then the reviewer → review 14.

## Working notes
- Studio studio_id `3ed7ad57-5b6d-4781-8ed4-93ff6e39c4a1`.
- **Rojo plugin not connected:** after any src commit, have the agent that committed mirror the changed files into Studio byte for byte (method in `handoff/43-sync.md`), then save_place. Testers verify length + hash before playing.
- Device Simulator may be on (iPhone XR 801×413). Tap offset: request x = GUI x + 47.
- Screenshots: use the Studio MCP `screen_capture`, never macOS screencapture (it raises a permission prompt).
- A `require` of a server module from `execute_luau` gets a separate module instance. Read state through a hook's `state` command.
- Playtesters: 3–4 steps per run. First-timers hit 40 turns; resume with SendMessage for the report.
- The reviewer has no Write tool: save its reply as `review/NN.md`.
- Next review number: 14. Next handoff number: 46.
- Register any new spec in `tests/run.luau`'s SPECS list.
