# F19 plan: report action on raid log entries

Status: plan for `build-feature` (2026-12-01). Owners: `ui-builder` (client), `scripter` (one small
server hardening), `reviewer`, `playtester`, `first-timer`.

done_when: "Every raid log entry has a report action that works on phone and PC and follows
Roblox's rules for reporting players; blocked players never match."

## Decision

1. **Report hands off to Roblox; the game collects nothing.** Game scripts cannot file an abuse
   report or open Roblox's report dialog for a chosen player (`Players:ReportAbuse` is
   Roblox-client-only). So the row's Report button opens a small **Report card** that names the
   player by `@username` and tells the player exactly where Roblox's own report lives. No
   free text, no game-side report store, no reward, no promise of an outcome. That is what
   "follows Roblox's rules" means here: Roblox receives and judges every report.
2. **Block is offered only when Roblox allows it from a game.** If the other player is in this
   server, the card has a Block button that calls `StarterGui:SetCore("PromptBlockPlayer", player)`
   (Roblox's own confirm prompt). For an offline raider (the usual case: async raids) the card says
   how to block from their Roblox profile.
3. **No in-game "hide this raider" list. Decided no.** Keep it simple, reversible:
   - Roblox's block list is already the one source of truth and is enforced both ways (below).
   - A game-only hide list has no social cost, so every defender would hide every strong raider: a
     free permanent shield that undoes the steal loop (the 2026-11-30 block-cap entry in
     `DECISIONS.md` accepts this risk for real blocks only because a block is a real social action).
   - It would need a new profile field, a new snapshot field, a new remote, an undo screen and new
     revenge rules. None of that is reversible once saves carry it.
   - Revisit after launch if analytics or players ask for it.
4. **No new remote, no Net/Types/Config key change, no data migration.** The client knows whether
   a userId is in the server (`Players:GetPlayerByUserId`), and a block reaches the server through
   the existing `ReportBlocked` remote (RaidApi already re-sends the list ~6 s after
   `PlayerBlockedEvent`).
5. **One server hardening (closes a real gap in "blocked players never match").** Today the
   raider's OWN block list is only the session report (`SnapshotService.blockedBy`). Until the
   client's first `ReportBlocked` arrives, or if `GetCore("GetBlockedUserIds")` fails (it is
   allowed to skip), the portal (`MatchmakingService.computeTargets`) and async `StartRaid`
   (`AsyncRaid.luau:631`) apply nobody from the raider's own list. Fix: fall back to the raider's
   last snapshot list, as live revenge's `listBlocks` already does; unreadable fails closed.

## Where "blocked players never match" is enforced today (confirmed)

| Path | Raider's own list | Target's list | Code |
|---|---|---|---|
| Raid Portal rows | session report only (gap, fixed here) | snapshot `blockedUserIds`; unreadable snapshot never shown | `MatchmakingService.computeTargets` -> `Matchmaking.selectTargets`, `snapshotBlocks` |
| Async `StartRaid` | session report only (gap, fixed here) | snapshot list, ignored for revenge (F16) | `AsyncRaid` -> `RaidRules.canStartAsync` (private checks last, answers `Unavailable`) |
| Revenge rows | same set as the portal | ignored (F16) | `Matchmaking.revengeTargets` |
| Live revenge join / landing | session report, else own snapshot; unreadable -> `Busy` | ignored (F16) | `MatchmakingService.check` / `listBlocks`, `Matchmaking.liveRevengeToken` |

Specs already covering it: `Matchmaking.spec` (selectTargets, snapshotBlocks, cleanBlockList,
liveRevengeToken), `AsyncRaidRules.spec` ("blocks refuse both ways", revenge exceptions). Scenarios
14 and 16 in `tests/SCENARIOS.md`.

Not covered and not "matching": a plain live steal between two players who happen to share a
server (`RaidRules.canGrabLive` reads no block list). Roblox places players in servers; see the open
question at the end. F19 does not change it.

## Player-facing flow

### Row (unchanged size, new behaviour)
- Every row, Incoming and Outgoing, keeps the `Report` ghost button: 68 x 44 px
  (`Theme.size.tapMin` = 44, the GDD minimum), placed between the action and Replay as today. Text
  label stays (first-timer 09: a lone flag icon was not understood; there is no room for both at
  801 x 413).
- Tap: the Raid Log panel hides (one popup at a time) and the Report card opens. The toast
  `Strings.reportHint` is no longer used.
- The PC "Recent raids" feed has no per-row buttons; tapping it opens the full log as today.

### Report card
`LogKit.popup` with the `neutral` accent (`C.line`, as `LogKit.ghost`) and ribbon **Report**.
Size `UDim2.fromScale(0.64, 0.74)`, max 520 x 360 px, position (0.58, 0.5) like the log (keeps the
left stack and the top-left Roblox button clear), `PanelFit.bind`, `PadNav.register`. Close X top
right. Body text `Theme.type.body` (at least 14 px), wrapped, left aligned.

Header (all variants): `LogKit.avatar` 48 px, then **@{name}** in `title` style; caption under it in
`caption` style: the row's existing time line (`Strings.logAgo`, e.g. "2h ago").

**Variant InServer** (`Players:GetPlayerByUserId(otherUserId)` is a Player and the name loaded):
- "Report them to Roblox:"
- Touch: "Tap the Roblox button at the top left, choose Report, then pick @{name}."
- Keyboard and mouse: "Press Esc, choose Report, then pick @{name}."
- Gamepad: "Open the Roblox menu, choose Report, then pick @{name}."
- "Block them and you won't be matched with them in raids."
- Only when the row's revenge is live (`canRevenge`): "Blocking also ends your revenge on them."
- Buttons, right aligned: **Block** (`LogKit.ghost`, 96 x 44) and **Done** (`go`, 112 x 48).

**Variant Offline** (not in this server, name loaded):
- "@{name} isn't in this server."
- "To report them, find @{name} in the Roblox app or website, open the menu on their profile and
  choose Report."
- "If you block them there, you won't be matched with them in raids from your next visit."
- Button: **Done**.

**Variant Unknown** (`RaidApi.nameFor` returned `Strings.raiderFallback`):
- "We couldn't load this player's name. Try again in a moment, or report from the Roblox menu."
- Button: **Done**.

Footer, all variants, `caption` style, `inkMute`: "Reports go straight to Roblox. This game never
sees them."

Behaviour:
- **Done**, the X and Esc (PC) close the card and show the Raid Log again (`panel.Visible = true`,
  scroll position kept). Opening the left menu, `RaidApi.raidStarted`, or a new log render closes
  the card without reopening the log.
- **Block**: re-read `Players:GetPlayerByUserId(id)`. Still here: close the card (back to the log)
  and call `pcall(StarterGui.SetCore, StarterGui, "PromptBlockPlayer", player)`; Roblox's own prompt
  shows on top. Gone: swap to the Offline variant in place. If the `pcall` fails: keep the card,
  hide the Block button and replace the block line with "Block them from the Roblox menu: open it,
  find @{name} and choose Block." No game state changes on any path; a completed block reaches the
  server through the existing `PlayerBlockedEvent` -> `ReportBlocked` path.
- While the card is open, `Players.PlayerRemoving` / `PlayerAdded` for that userId swaps the
  variant in place.
- Usernames come from `Players:GetNameFromUserIdAsync` (Roblox-moderated); nothing typed by a
  player is shown, so no text filter is needed.

Engine APIs: `SetCore("PromptBlockPlayer")`, `GetCore("GetBlockedUserIds")` and the
`PlayerBlockedEvent` / `PlayerUnblockedEvent` core events are the ones the producer research and
`RaidApi` already rely on; each call is in `pcall` with the fallback above. **Not used, because we
are not sure a game may call them or what their menus contain:** `GuiService:SetMenuIsOpen`
(opening the Roblox menu from a script) and `GuiService:InspectPlayerFromUserId` (whether its
inspect menu offers Report). The copy points at the Roblox button instead.

## Changes, file by file

### Client (`ui-builder`)
| File | Change |
|---|---|
| `src/Client/Hud/ReportMath.luau` (new, pure, `--!strict`) | `ReportMath.variant(inServer: boolean, nameKnown: boolean): "InServer" \| "Offline" \| "Unknown"` (Unknown wins); `ReportMath.stepKey(mode: "touch" \| "desktop" \| "gamepad"): string` -> the Strings key; `ReportMath.showRevengeLine(variant, canRevenge): boolean`. No Roblox services, so Lune tests it like `LabelMath` |
| `src/Client/Controllers/ReportCard.luau` (new; required by RaidLogController, not a started controller) | `ReportCard.build(gui: ScreenGui)` once; `ReportCard.open(entry, name: string, canRevenge: boolean, onBack: () -> ())`; `ReportCard.close(reopenLog: boolean)`; `ReportCard.isOpen()`. Builds the card above, picks copy with `ReportMath`, input mode from `HudLayout.mode(Theme.touchEnabled(), Theme.keyboardEnabled())` plus `UserInputService.GamepadEnabled`, Block via `pcall(SetCore)` |
| `src/Client/Controllers/RaidLogController.luau` | Report `Activated`: `panel.Visible = false; ReportCard.open(entry, name, canRevenge, function() panel.Visible = true end)`. Build the card in `start()` on the RaidLog ScreenGui. Close it (no reopen) in the `menu.onChanged(open)`, `raidStarted` and `render` paths. Drop the `Toast.show(Strings.reportHint)` call |
| `src/Client/Hud/Strings.luau` | Add `reportTitle`, `reportLead`, `reportStepTouch`, `reportStepKeys`, `reportStepPad`, `reportBlockLine`, `reportBlockEndsRevenge`, `reportBlockFallback`, `reportOffline`, `reportOfflineHow`, `reportOfflineBlock`, `reportUnknown`, `reportFooter`, `reportBlock` ("Block"), `reportDone` ("Done") with the exact copy above (`{name}` via `Strings.format`). Remove `reportHint` once unused. `logHelp` stays |
| `src/Client/Raid/RaidApi.luau` | No change (block re-report already exists) |

### Server (`scripter`)
| File | Change |
|---|---|
| `src/Shared/Matchmaking.luau` | Add pure `Matchmaking.ownBlockList(session: { number }?, snapshot: (DenSnapshot \| false)?): { number }?`: the session list when present (even empty); else the snapshot's `blockedUserIds` or `{}` when the snapshot is `false` (none saved) or has no list; `nil` when the snapshot is `nil` (could not read) |
| `src/Server/Services/MatchmakingService.luau` | `computeTargets`: build `blocked` from `Matchmaking.ownBlockList(session, snapshot)` where `session = SnapshotService.blockedBy(userId)` and `snapshot = SnapshotService.get(userId)` is read only when `session` is nil; `nil` -> return `{}` (fail closed, like an unreadable target). `listBlocks` may call the same helper (behaviour unchanged). Studio hook: add `hook:Invoke("block", "own")`: clear the session report and save the caller's own test snapshot listing `-1000101`, to show the fallback |
| `src/Server/Services/SnapshotService.luau` | Studio + Memory only helper to clear one session report for the hook (`clearBlockedTest(userId)`); no change to live behaviour |
| `src/Server/Raid/AsyncRaid.luau` | `raiderBlocked`: the same `ownBlockList` read. When it is `nil` pass `{ targetUserId }` so `canStartAsync` refuses `Blocked` at its normal place among the private checks (public answer `Unavailable`, ordering unchanged, no `RaidRules` or `Types` edit). Comment why |
| `src/Shared/Net.luau`, `Types.luau`, `Config.luau`, `RaidRules.luau`, `Escrow.luau` | No change |

## Remotes
None added. Existing `ReportBlocked` is unchanged: RemoteEvent `({ number })`, distinct positive whole
userIds, at most `Config.Matchmaking.maxBlockedUserIds` (200), else ignored; `Net.Limits.ReportBlocked`
2 per 10 s; the client debounces changes by 6 s. A Block made from the card produces one extra
report at most.

## docs/contracts.md (same commit as the server change)
- § Matchmaking, bullet "Blocked players never match": add "The raider's own list is the session
  report, else the raider's last snapshot list (`Matchmaking.ownBlockList`). Unreadable fails
  closed: the portal shows no rows; `StartRaid` answers `Unavailable`."
- § Matchmaking, new short "Reporting (F19)" paragraph: no remote and no stored report; the Raid
  Log's Report card hands off to Roblox's report flow; Block calls
  `SetCore("PromptBlockPlayer")` only for a player in this server, and the new list reaches the
  server through `ReportBlocked`; blocks made on a Roblox profile outside the game apply from the
  next join (the list is read on join); log rows are never hidden; there is no game-side hide list.
- Studio hook list: `block "own"`.
- No `Types`/`Net`/`Config` key changes, so this is a doc update; `reviewer` still reads it with the
  code (review 19).

`DECISIONS.md` (producer): "F19: report hands off to Roblox; Block only for in-server players; no
in-game hide list (simple, reversible, no free shield); own block list falls back to the last
snapshot, fail closed."

## Lune specs
- `tests/specs/Matchmaking.spec.luau`, new test "ownBlockList: session wins, else last snapshot,
  unreadable is unknown": session `{}` with snapshot `{ blockedUserIds = {7} }` -> `{}`; session nil +
  that snapshot -> `{7}`; session nil + `false` -> `{}`; session nil + snapshot without the field ->
  `{}`; session nil + `nil` -> `nil`.
- `tests/specs/AsyncRaidRules.spec.luau`, new test "an unknown own list refuses as Blocked, after
  the public checks": `raiderBlocked = { target }` with a shielded target still answers `Shielded`
  (ordering kept); with an open target answers `Blocked`; `RaidRules.publicRefusal(Blocked)` is
  `Unavailable`.
- `tests/specs/ReportMath.spec.luau` (new): variant table (in/out of server x name known/unknown;
  Unknown wins), `stepKey` for touch/desktop/gamepad, revenge line only for InServer with
  `canRevenge`.
- `tests/specs/RaidServiceSource.spec.luau` (or a new `MatchmakingSource` case): `AsyncRaid.luau` and
  `computeTargets` read the raider's list through `Matchmaking.ownBlockList`, not
  `SnapshotService.blockedBy` alone.

## Playtest script (`playtester`, one client, memory profiles)
Setup as `evidence/F09-A.md`: `StudioMemoryProfiles` true, `StudioAsyncRaids` true for the run, a
temporary driver gives the Studio user one real Incoming entry from test raider -1000501 (escrow
path) plus a display-only Incoming log entry with `otherUserId = 1` (a real account, so a real
username shows), and one Outgoing entry.

1. **Phone 801 x 413 touch.** Open the Raid Log. Every row (Incoming and Outgoing) shows Report, at
   least 44 px tall, not overlapping Replay/Revenge. Screenshot `evidence/F19-A-log.jpg`.
2. Tap Report on the `otherUserId = 1` row: the log hides, the card shows the **Offline** copy with
   the real `@username` and the footer; no text clipped. Screenshot. Tap Done: the log is back at
   the same scroll. Tap Report on the -1000501 row: **Unknown** copy. Close with the X: log back.
   Screenshot both.
3. **PC 1280 x 720, keyboard.** Repeat step 2 for the `otherUserId = 1` row; Esc closes the card and
   returns to the log; the live-revenge row's card would show the keyboard step copy if the player
   were in the server (copy checked by `ReportMath.spec`). Screenshot.
4. **Blocked never match** (server command bar, `MatchmakingTestHook`): `seed`, `targets` lists
   -1000101; `block "raider"` -> not listed; `block "defender"` -> not listed; `block "own"` (no
   session report, own snapshot lists it) -> not listed, and a direct `StartRaid(-1000101)` answers
   `{ reason = "Unavailable" }`; `unblock` -> listed again; `clear`.
5. Client and server Output: no new errors. Save `evidence/F19-A.md` with the screenshots.

Deferred to the end-of-phase two-client session (no multiplayer testing yet): the InServer variant,
Roblox's Block prompt from the card, the re-sent `ReportBlocked` list within about 6 s, and the
blocked player then missing from the other's portal. `first-timer` runs once on the card at
801 x 413 (Raid Log is player-facing).

## Open questions
1. **Live steals between players in the same server ignore block lists** (`canGrabLive`). Not
   matchmaking, so outside done_when as written, and adding it would also hand a defender a way to
   wall off one raider in a shared server. Recommendation: leave it; producer records it (or files
   it for after launch).
2. Roblox's profile menu wording ("Report") differs slightly between the app and the website; the
   copy says "open the menu on their profile and choose Report" to cover both. `first-timer` checks
   it reads clearly.
