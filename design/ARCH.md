# Raid Night — architecture

How the game is built. The `architect` owns this file. It is a map: the detailed contract for
every type, remote and rule is `docs/contracts.md`, and the code is the final word. Written on
2026-11-30 from the code on `main`, in the shape the playbook's architect uses (note 31).

## Folders and owners
| Folder | Maps to | Writer |
|---|---|---|
| `src/Server` | ServerScriptService.Server | `scripter` |
| `src/Shared` | ReplicatedStorage.Shared (visible to players) | `scripter` |
| `src/Client` | StarterPlayerScripts.Client | `ui-builder` |
| `tests/specs`, `tests/lib`, `tools/sim` | Lune, not in the game | `scripter` |
| The place: world, lighting, effects | Studio, through MCP | `world-builder` |
| `design/` | — | `designer`, `architect` |
| `tests/SCENARIOS.md`, `evidence/`, `passes` in `features.json` | — | `playtester`, `first-timer` |
| `assets/LEDGER.md` | — | `asset-librarian` proposes, the owner approves |

`src/Server/Packages/ProfileStore.luau` is vendored. Never edit, lint or reformat it.

## Server modules
| Module | Job |
|---|---|
| `Services/DataService` | The only writer of player profiles (ProfileStore, session-locked). Settings and onboarding remotes |
| `Services/EscrowService` | Cross-profile transfers, exactly once, with recovery after a crash |
| `Services/IncomeService` | Glow accrual, collect, eggs, placement, den upgrades |
| `Services/RaidService`, `Raid/*` | Live stealing, lockdown, async raids in pocket dens, gear, tutorial den, replays |
| `Services/MatchmakingService`, `SnapshotService` | Den snapshots and raid targets |
| `Services/PurchaseService` | `ProcessReceipt`, passes and products, the Glow factor |
| `Services/NotificationService` | One notification per player per day, opt-in state |
| `Services/AnalyticsService` | Events, funnels, economy sources and sinks |
| `Services/DenWorldService`, `Raid/Kit` | Builds dens from kit pieces; greybox when a piece has no asset |

## Pure logic (`src/Shared`)
`Economy`, `RaidRules`, `Escrow`, `Matchmaking`, `GearRules`, `NotificationRules`, `Profile`,
`Replay`, `RateLimit`, `Analytics`, `Plots`, `WorldKit`, `CritterVisuals`, `CritterCatalog`.
No Roblox services, no `os.time()`, no randomness inside: `now` and random numbers are passed
in. 649 Lune tests cover them, including `EscrowSimulation` (1,000 raids with crashes, zero
duplicates).

## Saved data
| Store | Kind | Written by | Holds |
|---|---|---|---|
| Player profiles | ProfileStore over a DataStore | `DataService` only | Glow, critters, den, settings, onboarding, gear, purchases, raid log |
| `EscrowRecords` | DataStore | `EscrowService` | One record per in-flight transfer |
| Den snapshots | DataStore | `SnapshotService` | The copy of an offline den that raiders see |
| `RaidReplays` | DataStore | `Raid/ReplayStore` | One encoded replay per raid, with a 7-day index |
| `NotificationState_v1` | DataStore | `NotificationService` | Day claims and opt-in state |
| Matchmaking maps | MemoryStore | `MatchmakingService` | Presence, locks, target pools |

- Schema version: `Config.SCHEMA_VERSION` (1). New fields are optional with defaults; a breaking
  change adds a step to `migrations` in `src/Shared/Profile.luau`.
- A failed load never overwrites a save (ProfileStore). Saves happen on leave and shutdown.
- In Studio, `ServerStorage.StudioMemoryProfiles = true` keeps profiles in memory. Test profiles
  use IDs at or below -1,000,000.

## Remotes
Declared in `src/Shared/Net.luau`: `Net.Requests` (client asks, server answers), `Net.Pushes`
(server tells) and `Net.Limits` (the rate limit for each). Every handler checks permission,
argument types, value ranges and rate; the per-remote rules are in `docs/contracts.md`.
Replicated attributes are display only: the server never reads one to make a decision.

## Purchases
- Catalog: `Config.Purchases`. Every ID is 0 until the owner creates the product.
- Flow: `PurchaseService.ProcessReceipt` records the purchase ID in the loaded profile, grants,
  then returns PurchaseGranted. It returns NotProcessedYet when the profile isn't loaded.
- Robux-linked Glow multipliers fail closed for players restricted by PolicyService.
- No product has a random outcome.

## Rolls
Egg tier, species and mutation roll on the server in `IncomeService` from tables in
`Config` and `Economy`. The odds panel reads the same tables.

## Kill switches (`Config.Flags`)
| Flag | Default | Turns off |
|---|---|---|
| `raids` | true | Every kind of raid |
| `asyncRaids` | **false** | Offline raids and revenge |
| `purchases` | **false** | Robux products |
| `notifications` | **false** | Experience notifications |
| `trading` | false | Trading (not built) |

Switches block new actions only. Escrow recovery and in-flight transfers always finish.

## Analytics
The event table is `design/ANALYTICS.md` (a test checks the code against it). Funnels:
onboarding steps and the raid flow. Economy: every Glow source and sink. No names and no typed
text are logged. Events have only been seen in Studio, not in a published game's dashboard.

## Exploit surface
| A cheating client could try | Guard |
|---|---|
| Fire a remote with bad types, huge numbers, or in a loop | Validation and `RateLimit` per remote |
| Teleport into a den, grab from far away, jump the border during lockdown | Server-side range and position checks in `RaidService` |
| Leave or crash mid-steal to duplicate a critter | Escrow: debit, record, credit, each exactly once; recovery on load |
| Force a server shutdown mid-transfer | Escrow recovery; soak-tested with 7 forced stops, zero duplicates |
| Replay a purchase receipt | Purchase ID recorded in the profile before confirming |
| Raid the same player over and over | Pair limits, shields, daily loss caps, new-player protection |
| Read secrets from ReplicatedStorage | Nothing secret is in `src/Shared` |

The latest scored review is the highest-numbered file in `review/`.

## Never verified
Collected from `docs/archive/progress.md`. Each is a scenario in `tests/SCENARIOS.md`.
- Anything with two or more real clients: live stealing between two players, den ownership
  across players, gear against another player, a four-client session.
- Two servers: the session-lock kick, live revenge across servers.
- Real Robux purchases, a real notification send, the opt-in prompt's return value.
- Any screen at phone size.
