# Raid Night

A Roblox steal-and-collect game where your den earns, and gets raided, while you are offline.

Built with a team of Claude Code agents that follows the playbook in
`/Users/kianmalakooti/Documents/RobloxVault`. The idea, its score and the build checklist are in
that vault under `Games/Raid Night/`.

## Start a session
```bash
claude --agent producer
```
Then say "run the build". The producer works through `features.json` on its own, decides open
questions from the playbook and records them in `DECISIONS.md`, and stops only when it is time
for you to play the game (Gate C). It never publishes, pushes or spends Robux.

## Where things are
| File or folder | What it is |
|---|---|
| `CLAUDE.md` | Rules every agent follows |
| `BOARD.md` | In progress, blocked, waiting for you, gates |
| `features.json` | The task list. Done means `passes: true`, set only by the playtester |
| `design/GDD.md`, `design/ARCH.md` | What the game is; how it is built |
| `docs/contracts.md`, `docs/style-bible.md` | Detailed data and remote contract; art direction |
| `tests/SCENARIOS.md`, `evidence/` | Playtest scenarios and what testers saw |
| `review/` | The rubric and each scored code review |
| `handoff/`, `DECISIONS.md` | Notes between agents; the decision log |
| `assets/LEDGER.md` | Every external asset and its licence |
| `src/Shared`, `src/Server`, `src/Client` | The game |
| `tests/specs`, `tools/sim` | Lune tests and simulations |
| `docs/archive/` | History from before the playbook retrofit (2026-11-30) |

## Checks
```bash
lune run tests/run.luau
```
Expected: `649 passed, 0 failed`. Format, lint and type check commands are in `CLAUDE.md`.

## Tools
Installed through Rokit from `rokit.toml`: Rojo, StyLua, selene, Lune. `luau-analyze` comes from
the Luau release. Studio connects through its built-in MCP server (`.mcp.json`) and the Rojo plugin.
