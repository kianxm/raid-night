# Raid Night

Roblox steal-and-collect game: your den earns Glow and gets raided while you are offline, and a
notification names the raider so you come back for revenge. Scripts are synced between this folder
and Roblox Studio with Rojo.

This project is built from the playbook in `/Users/kianmalakooti/Documents/RobloxVault`. Read
`Playbook/00 Start Here.md` there first, then only the note the task needs. The playbook is the
source for how to design, build, test and launch. Where this file and the playbook disagree on
how *this* game's code works, this file wins. Lessons in the vault's `Lessons/` outrank both.

## Read first
1. `BOARD.md`: what is in progress, blocked and waiting for the owner.
2. `design/GDD.md`: what the game is. `design/ARCH.md`: how it is built.
3. `features.json`: the task list. A feature is done only when `passes` is true.
4. The latest file in `handoff/`.

## Language and style
- Luau, not Lua or JavaScript. `--!strict` in every module.
- `task.wait()`, `task.spawn()`, `task.delay()`. Never `wait()`, `spawn()`, `delay()`.
- Check the current API reference before using an engine API you're unsure of.

## Layout
- `src/Server` → ServerScriptService.Server
- `src/Client` → StarterPlayerScripts.Client
- `src/Shared` → ReplicatedStorage.Shared. Anything here is visible to players.
- `tests/` → Lune specs for pure logic, plus `SCENARIOS.md` for Studio playtests.
- `tools/sim/` → economy and onboarding simulations.
- `design/`, `features.json`, `BOARD.md`, `DECISIONS.md`, `handoff/`, `evidence/`, `review/`,
  `assets/LEDGER.md`, `release/` → the team's shared state (playbook note 31).
- `docs/contracts.md` → the detailed contract for data, remotes and rules. `docs/style-bible.md`
  → art direction. `docs/archive/` → history from before 2026-11-30; read only to look something up.

## Rules
- The server owns currency, inventory, rewards, prices and every luck roll.
- Every remote handler validates type, value, permission and rate. The client sends IDs, never
  prices or amounts. Remotes are declared in `src/Shared/Net.luau` with their limits.
- One module talks to player saves: `DataService` (ProfileStore). Nothing else writes profiles.
- **Never duplicate or lose a critter.** Every move between two players goes through
  `Escrow.luau` and `EscrowService`. Never write another player's profile directly.
- **Pure logic stays pure.** Modules in `src/Shared` take `now` and random numbers as arguments
  and use no Roblox services, so Lune can test them without Studio.
- **Contracts change slowly.** A change to `Types.luau`, `Net.luau` or `Config.luau` keys updates
  `docs/contracts.md` in the same commit and gets a `reviewer` pass.
- All tuning numbers live in `src/Shared/Config.luau`.
- Purchases are granted in `ProcessReceipt` only, keyed on the purchase ID, safe to run twice.
- No Robux-bought randomness at launch, and nothing ever sells a stolen critter back.
- Every roll shows its odds on screen.
- UI is sized with Scale and must work at phone size. Keep the bottom corners and top left clear.
- Edit scripts as files. Use Studio MCP for running, inspecting and non-script objects.
- Insert only assets marked "approved" in `assets/LEDGER.md`.
- Work only in the test game. Never write to live data stores.

## Commands
| What | Command |
|---|---|
| All tests | `lune run tests/run.luau` |
| One spec | `lune run tests/run.luau Escrow` |
| Format | `stylua src tests tools` |
| Lint | `selene src` |
| Type-check pure logic | `luau-analyze src/Shared/*.luau src/Shared/Data/*.luau` |
| Sync to Studio | `rojo serve`, then connect the Rojo plugin |

## Workflow
- The producer runs unattended: it decides open questions from the playbook, records them in
  `DECISIONS.md`, and stops only at Gate C (the owner plays it) and Gate D (publish).
- One feature at a time, through the `build-feature` skill. One agent at a time on Studio.
- Work on `main`. Commit at every handoff. No worktrees, no stacked pull requests.
- Done means: the four commands above are clean, no errors in client or server Output during a
  playtest, a phone-size screenshot looks right, and the playtester saved evidence.
- Builders never flip `passes`. Testers never edit `src/`.
- Never publish, push, change live prices, spend Robux or message players. Those wait for the owner.
