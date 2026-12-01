# Board

The producer keeps this file. Start a session with `claude --agent producer` in this folder.

## Now
| Feature | Agent | Status | Started |
|---|---|---|---|
| — | — | Nothing in progress. Next: F01, then F16 | — |

## How to start
1. Read `CLAUDE.md`, then `handoff/00-retrofit.md`.
2. Run `lune run tests/run.luau` (expect 649 passed).
3. The owner opens Studio on the test place, runs `rojo serve` here and connects the Rojo plugin.
4. Run the `build-feature` skill. Features marked `"state": "built"` already have code: the
   work is to prove them with evidence, then fix what the playtester finds.

## Waiting for the owner
- **Push.** `main` holds everything locally and is not pushed. Pushing lands Phase 2 and closes
  the 25 open pull requests whose commits it contains.
- **Economy pace after Mythic eggs (F17).** Four options in `docs/archive/gate-report-phase2.md`.
- **Lockpick rule.** Keep "picks one lockdown after 8 seconds", or turn it off in `Config.Gear`.
- **Products.** Create passes and products in the Creator Dashboard and send the ids. Define
  VIP's other perks, the raid scout perk, timer skips, the event pass. Decide on a starter pack.
- **Notifications.** The Open Cloud key and the notification string. The optional storage-full
  notification: on or off.
- **Art source (F18, F20).** The image-generation pipeline is gone. Choose from the playbook's
  note 25: your own low-poly models, Roblox's generators, CC0 packs, or a paid modeller.
- **Proposed lines in `design/GDD.md`.** Reference game, audience, day-28 reason, reason to
  bring a friend, what is cut until after launch.
- **A market scan.** The vault has none; say "scan the market" there to score the idea.
- **Testers.** Anything needing several real people waits for one session near the end.

## Blocked
- Two-client and two-server scenarios (F06, parts of F01 and F10): need Studio's multi-client
  test or the owner's session. Try the multi-client test first; if it can't be driven, record
  "not run" and move on. Never report a pass that wasn't seen.
- Real purchases and a real notification send: need the owner's ids and key.

## Gates
- [x] A — scope approved (`design/GDD.md`, `features.json`). 2026-11-30: the owner said the idea
      stays and delegated the retrofit. Lines marked "proposed" are still open.
- [x] B — data schema and monetization approved (`design/ARCH.md`). The schema and the "no paid
      randomness" plan were approved by the owner in October (D-028, D-029, D-059 in
      `docs/archive/decisions-log.md`). Prices and product ids are still open.
- [ ] C — evidence reviewed and played by the owner
- [ ] D — published by the owner

## Cost log
| Phase | Tokens or cost before | After | Note |
|---|---|---|---|
