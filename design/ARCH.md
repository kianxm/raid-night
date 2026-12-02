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
| (runtime) `ReplicatedStorage.CritterTemplates.<speciesId>` | Script-free, scaled copies of loaded critter meshes for UI viewports (F20, `docs/contracts.md`); a missing child means use the old art | written by `CritterView` (server) |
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
Today they are static (a publish and restart to change). F22 makes them live: see "F22 — Live
kill switches" below.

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

## F22 — Live kill switches
Plan, 2026-11-30. Not built yet. Owner: `scripter` (`src/Server`, `src/Shared`, `tests/specs`);
scenarios: `playtester`. Source: note 33 ("Live flags from ConfigService with safe defaults;
`UpdateAvailable` → `Refresh()`"), review/01 ("Kill switches are static").

### Decision
- **Live source: Roblox Experience Configs (`ConfigService`)**, edited by the owner in the
  Creator Dashboard. Not a DataStore or MemoryStore: those need a writer (an admin remote, which
  note 33 forbids, or an Open Cloud key), and agents must never write live stores. Configs are
  official, versioned in the dashboard, and read-only to the game.
- **Off-only.** `effective[name] = Config.Flags[name] and live[name] ~= false`. A live value can
  switch a flag off and back to its committed value; it can never raise a flag above
  `Config.Flags`. So `purchases`, `notifications` and `asyncRaids` (committed `false`) stay off
  whatever the dashboard says. Turning one on stays a commit plus a publish, which only the owner
  does (Gate D). Why not an allowlist: off-only needs no list to keep in sync, a wrong or stale
  dashboard value can only fail safe, `purchases` needs real product IDs in code anyway, and
  `asyncRaids` has a rollout rule (D-049: old servers shut down first) that a live switch-on
  could break.
- **Fallback.** Before the first successful read, and when the source has never answered:
  committed `Config.Flags`. After a fetch error: keep the last known good values (an error never
  re-enables something the owner killed).
- **No remote.** No client can read or change a flag. Clients keep relying on server refusals
  (`SwitchedOff`), as today.

### Modules
| File | Kind | Job |
|---|---|---|
| `src/Shared/FlagRules.luau` (new) | Pure, `--!strict` | Resolve committed + live into effective flags; state machine for loads, errors and retries; diff. `now` passed in |
| `src/Server/Services/FlagService.luau` (new) | Server | The only reader of `Config.Flags` and of `ConfigService`. Holds the effective flags, polls, notifies listeners |
| `src/Shared/Config.luau` | Contract | New `Config.LiveFlags` tuning table. `Config.Flags` unchanged and still frozen |
| `src/Server/Main.server.luau` | Server | `"FlagService"` first in `order` |

`FlagRules` API (pure, no Roblox services):
- `FlagRules.keyFor(name) -> string`: the dashboard key, `Config.LiveFlags.keyPrefix .. name`
  (`flag_raids`, `flag_asyncRaids`, `flag_purchases`, `flag_notifications`, `flag_trading`).
- `FlagRules.resolve(committed, live: { [string]: any }?) -> (effective, ignored: { string })`.
  Only an exact boolean `false` lowers a flag. `true`, nil and a missing key keep the committed
  value. A non-boolean value and an unknown name are ignored and listed in `ignored` (FlagService
  warns). `effective` is frozen and has every committed name.
- `FlagRules.new(committed) -> State` and `FlagRules.apply(state, result, now) -> (State, changed: { string })`.
  `result` is `{ ok = true, live = {...} }` or `{ ok = false }`. Success: resolve, `loadedAt = now`,
  `failures = 0`. Failure: effective unchanged, `failures += 1`,
  `nextRetryAt = now + FlagRules.retryDelay(failures)`. `changed` lists the names whose effective
  value moved.
- `FlagRules.retryDelay(failures) -> number`: `retryBaseSeconds * 2^(failures - 1)`, capped at
  `retryMaxSeconds` (5, 10, 20, 40, 60, 60...).

`FlagService` API (server only):
- `FlagService.get(name) -> boolean`. An unknown name warns and returns `false` (fail closed).
- `FlagService.killSwitches() -> Escrow.KillSwitches`: the frozen effective table, passed straight
  to `Escrow.canStartTransfer`.
- `FlagService.onChanged(fn: (name, on, wasOn) -> ())`. Called synchronously right after the swap,
  each listener under `pcall`. Listeners must not yield.
- `start()`: in a live server, spawns the first `ConfigService:GetConfigAsync()` (under `pcall`)
  and waits up to `firstLoadWaitSeconds` for it before returning, so a server that starts while
  raids are killed does not open raids for its first seconds. On timeout it returns with the
  committed values and keeps trying. Connects the snapshot's `UpdateAvailable` → `Refresh()` →
  re-read every `flag_*` key → `FlagRules.apply`. A `pollSeconds` loop backs that up: no snapshot
  yet → retry `GetConfigAsync` when `nextRetryAt` is due; snapshot held → `pcall(Refresh)` and
  re-read. Prints one line per change: `[FlagService] raids on -> off (live)`, and warns for each
  `ignored` key (once per value, not every poll).

New Config keys (`Config.LiveFlags`): `pollSeconds = 30`, `firstLoadWaitSeconds = 5`,
`retryBaseSeconds = 5`, `retryMaxSeconds = 60`, `keyPrefix = "flag_"`. Target: a dashboard change
takes effect on running servers within 60 s.

**Check before coding** (note 33's last rule): read the current Creator Hub pages for
`ConfigService` and `ConfigSnapshot`. Confirm the names `GetConfigAsync`, `GetValue`,
`UpdateAvailable` and `Refresh`; whether `Refresh` yields or errors with nothing new; what
`GetConfigAsync` does when no config was ever published (note 33: it throws); key-name rules; and
whether Studio can read configs. Adjust names to the docs, not to this plan.

### Call sites (every read of `Config.Flags` in `src/Server`)
| File:line today | Becomes |
|---|---|
| `Raid/AsyncRaid.luau:541` | `Escrow.canStartTransfer(FlagService.killSwitches(), "Async", isRevenge)` |
| `Services/RaidService.luau:350` (`liveAllowed`, also used by Gear and prompt visibility) | `Escrow.canStartTransfer(FlagService.killSwitches(), "Live", isRevenge)` |
| `Services/EscrowService.luau:833-836` (`canStartTransfer`) | `local live = FlagService.killSwitches()`; the Studio branch becomes `{ raids = live.raids, asyncRaids = true }` |
| `Services/MatchmakingService.luau:456` | `local flags = FlagService.killSwitches()`, then `flags.raids and flags.asyncRaids` |
| `Services/MatchmakingService.luau:479` | `FlagService.get("raids")` |
| `Services/MatchmakingService.luau:574-575` | `{ raids = FlagService.get("raids"), asyncRaids = true }` / `FlagService.killSwitches()` |
| `Services/PurchaseService.luau:120` (`policyOf`) | `FlagService.get("purchases")` |
| `Services/NotificationService.luau:93` (`enabled`) | `FlagService.get("notifications")` |
| `Services/IncomeService.luau:294` (`glowSettings`) | A cached `purchasesEnabled`, set at start from `FlagService.get("purchases")` and changed only in an `onChanged` listener: accrue every loaded player (`glowEntries`) at the OLD settings with `now`, then swap, in one block with no yield |

The IncomeService change matters: `Economy.accrueBoosted` pays the whole gap since the last
accrue at the settings it is given. A live flip read directly would pay that gap at the new
factor, backwards. This is the same accrue-first rule `setGlowInputs` already follows.

Also update the comments that name `Config.Flags` in those files, in `Shared/Escrow.luau:459`
("Pass `FlagService.killSwitches()` in"), `Shared/Economy.luau:105,114,214,360` and
`Shared/RaidRules.luau:213,727`, and the header of `Config.luau` (lines 5-7 mention a config
DataStore overlay; point to FlagService instead). `Config.Gear.enabled` and `lockpick.enabled`
stay static. Making them live is a later, separate change.

### What a switch does to work already running
| Flag turned off | Stops | Finishes untouched |
|---|---|---|
| `raids` | New grabs (the hold re-checks 10 times a second, so a hold in progress cancels), new escrow transfers, new async raids, gear use, `GetRaidTargets`, new raid locks, revenge joins | Every escrow record already in `Pending` or `Debited`: `advance` and `recover` take no flags (guarded by a Lune test today). Escrow retries after an unconfirmed create re-read the record uncached (`UseCache = false`), so a retry that is refused had nothing moved |
| `asyncRaids` | New async and revenge transfers | Same as above |
| `purchases` | Shop offers (empty), perks, Robux-linked Glow factor (accrued first, then 1) | A receipt that arrives while off answers `NotProcessedYet` and grants nothing; Roblox redelivers it, and it is granted once `purchases` is back. A receipt already recorded on a profile is acknowledged on redelivery as today |
| `notifications` | New sends and opt-in prompts | A send already in its HTTP call |

A live carry or a pocket raid that has not reached escrow when `raids` goes off is not torn down:
it runs to its end, its escape is refused, nothing moves, and the lock is released. This is
D-002's rule unchanged. Known cost: a revenge token spent at an async raid's start is lost if
the kill lands mid-raid. It only happens in an emergency, so it is accepted.

### Studio and tests (no live store, no dashboard)
In Studio, FlagService does not call ConfigService unless `ServerStorage.StudioUseLiveConfig = true`.
It reads these ServerStorage attributes instead, only behind `RunService:IsStudio()`, and listens
to `GetAttributeChangedSignal` so a change mid-play is a live change on a running server:
- `StudioFlagOff_<name>` (boolean true): forces that flag off on the running server, through the
  same off-only `FlagRules.resolve`. It can only lower a flag. To test `purchases` or
  `notifications` going off, turn them on first through the existing Studio hooks
  (`ReceiptTestHook` flag on); `StudioFlagOff_` still wins over the hook. `StudioAsyncRaids` stays
  as it is.

Set them through MCP on the server during play, never in edit mode, and never save them into the
place. A live server never reads them.

Lune specs:
- `tests/specs/FlagRules.spec.luau` (new, pure):
  - `false` lowers a flag; `true`, nil and missing keep it.
  - No live table can raise a flag: committed `false` stays `false` for every value type. Include
    a seeded property run of 1,000 random live tables, with random numbers passed in.
  - Non-boolean and unknown keys are ignored and reported.
  - A failure before any success gives committed values; a failure after a success keeps last
    known good; success after failures resets `failures`.
  - `retryDelay` gives 5, 10, 20, 40, 60, 60.
  - `changed` lists exactly the moved names.
  - Output is frozen.
  - Run against the real `Config.Flags`: `purchases`, `notifications` and `asyncRaids` stay
    `false`.
- `tests/specs/FlagServiceSource.spec.luau` (new, source guards):
  - No file under `src/Server` except FlagService contains `Config.Flags`.
  - `src/Shared` and `src/Client` never mention `FlagService`.
  - FlagService creates no `RemoteEvent` or `RemoteFunction`, and `Net.luau` declares nothing
    that names a flag.
  - Every `GetAttribute` in FlagService sits inside an `IsStudio()` branch.
  - `GetConfigAsync` and `Refresh` run under `pcall`.
  - `UpdateAvailable` is connected.
  - `Main.server.luau` lists `"FlagService"` first.
- Update `RaidServiceSource.spec` (the check string becomes
  `Escrow.canStartTransfer(FlagService.killSwitches(), "<kind>"`, and `Config.Flags` count 0) and
  `EscrowKillSwitch.spec` ("EscrowService reads FlagService only inside canStartTransfer").
- Add to `EscrowKillSwitch.spec`: switch everything off inside the `advance` hook at each step
  of a live and an async transfer. Every record created before the flip still ends Committed,
  each critter is in exactly one profile, and Glow is conserved.
- Add to the Economy spec: accrue 100 s boosted, flip `purchasesEnabled` with accrue-first, accrue
  100 s more. The total equals 100 s at the boosted factor plus 100 s at 1.
- `Config.spec`: `Config.LiveFlags` keys present, numbers positive, `keyPrefix` a non-empty string.
  The existing "flags are frozen" test stays.

Studio scenarios for `tests/SCENARIOS.md` (`StudioMemoryProfiles = true`, one client, TestHook
stand-in den):
1. No attributes: Output prints committed values with source `studio`.
2. Mid-carry, set `StudioFlagOff_raids = true`. The escape is refused, the critter is back on its
   pad, and the raider's profile is unchanged. New grabs and `UseGear` answer `SwitchedOff`. Clear
   it: grabs work with no restart.
3. Park a transfer in `Debited` (`StudioAsyncRaids = true`, `StudioEscrowPause = "deliveredDebit"`,
   as in the archived phase 1 hook), set `StudioFlagOff_raids = true`, and release the pause. The
   record reaches Committed and the critter is in the raider's profile once.
4. `ReceiptTestHook:Invoke("flag","on")`: shop offers and `IncomeService.glowFactor` show the boost.
   `StudioFlagOff_purchases = true`: offers are empty and the factor is 1, and the Glow earned
   before the flip was paid at the old factor.
5. A live `true` never raises `asyncRaids`: it stays off (covered by `FlagRules.spec`).
6. A non-boolean live value is ignored with one warning (covered by `FlagRules.spec`; needs a real config in Studio).

Not verifiable by agents (goes to "Never verified" and the Gate C checklist): a real dashboard
change in the test game's Experience Configs reaching a running server within 60 s
(`StudioUseLiveConfig = true` in a Studio session, or a running test-game server), and a real
receipt held at `NotProcessedYet` while `purchases` is off (product IDs are still 0). The owner
should publish an initial config with `flag_raids = true` so `GetConfigAsync` has something to
load.

### Contract changes (`docs/contracts.md`, same commit, `reviewer` pass)
- "Kill switches":
  - `Config.Flags` is the committed ceiling and the fallback. Effective is `Config.Flags AND live`.
  - Services read `FlagService.get` and `FlagService.killSwitches()`, never `Config.Flags`.
  - Dashboard keys `flag_<name>` are booleans, and only `false` has an effect.
  - Last known good is kept on error. The `onChanged` contract: synchronous, no yield.
  - IncomeService accrues first on a `purchases` change.
  - Receipts answer `NotProcessedYet` while `purchases` is off.
  - The 60 s target.
- New `Config.LiveFlags` table and the `FlagRules` API.
- Studio attributes list (around line 65): add `StudioFlagOff_<name>` and
  `StudioUseLiveConfig`.
- Replace `Config.Flags` with the FlagService call at lines ~320, 386, 546, 547, 566, 639, 683,
  755, 1029 and 1052.
- This file: add `FlagService` to Server modules and `FlagRules` to Pure logic once built.

## F23 — Night events (Haunted Moon)
Plan, 2026-12-01. Not built yet. Source: GDD "Week-two update: Haunted Moon (F23)". Owners:
`scripter` (`src/Server`, `src/Shared`, `tests/specs`, `tools/sim`), `ui-builder` (`src/Client`),
`world-builder` (wisp art, Sky), `playtester` (scenarios). Built once; each later event is a new
`Config.Events.list` row only.

### 1. Config
- `Config.Flags.events = false` (committed). The kill switch for every event. It goes live through
  FlagService like the others (`flag_events`, off-only): the dashboard can only turn it off.
  Turning it on is one Config line in the owner's week-two publish (Gate D), together with the
  dates. Read it only through `StudioFlags.eventsOn()` (new, beside `asyncRaidsOn`): it is
  `FlagService.get("events")`, or, in Studio only, `ServerStorage.StudioEvents == true`. A
  `StudioFlagOff_events` still wins over the force-on. Add `events` to the "stay false" check in
  `FlagRules.spec` only while it is committed false. Do not assert its value in `Config.spec`.
- `Config.Events`: the GDD sketch exactly, plus these additive keys:
  - `tickSeconds = 1`: the event clock.
  - `pickupCheckSeconds = 0.2`: the wisp range check.
  - `maxWindowSeconds = 7 * DAY`: a longer window is bad data and counts as off.
  - Per event, an optional `lighting.sky = { MoonAngularSize = 30 }` for the "large pale moon".
- **Dates.** The committed `startsAt`/`endsAt` stay `0`/`0` (unscheduled = off). The owner sets the
  real unix-second UTC dates in Config only, in the same publish that sets `events = true`. The
  producer may propose them in `DECISIONS.md` once the launch date is known. Nothing else is
  needed on the day: the clock opens and closes the window.
- **Studio clock** (ServerStorage attributes, read only behind `RunService:IsStudio()`, set through
  MCP during play, never saved into the place):
  - `StudioEventNow` (number, unix s): replaces `now` for every event decision (the window, the
    daily cap's UTC day, the buy).
  - `StudioEventOpen` (string event id): forces that row open from the moment the attribute is set
    for `StudioEventSeconds` (number, default 3600). The server passes a copy of the row with that
    window (`Events.withWindow`). Clearing it closes the window on the next tick.

  Both are needed because a 0/0 row can never be opened by a fake clock.

### 2. Saved data (no migration, no `SCHEMA_VERSION` bump)
- **New optional fields on `PlayerProfile`.** Missing means the default (D-005), and an old-save
  test is required:
  - `moonShards: number?`, default 0;
  - `eventBuys: { [string]: number }?`, keyed `"<eventId>/<itemId>"`, default none;
  - `eventShardsToday: { day: number, amount: number }?`, with `day = floor(now / 86400)`, default
    none.

  Readers in `Events` turn a corrupt value (non-number, NaN, negative, inf) into the default.
  `Profile.new` sets none of them.
- **Mutation:** already stored. `Critter.mutation: Types.Mutation` ("None" | "Shiny" | "Moonlit" |
  "Haunted" | "Golden") is persisted, carried by escrow and snapshots, drawn by `CritterView`, and
  paid by `Economy` through `Config.Mutations`. Today every egg writes "None". The Moon Egg is the
  first writer of any other value. No type change.
- **Midnight Mew:** the row already exists in `Data/Critters.luau` (`midnight_mew`, Secret, 4,000 Glow/s since
  the F23 sim, VeryHeavy, `eventOnly = true`). `Economy.rollSpecies` already skips `eventOnly` rows.
- **Mew art:** it has no `Data/CritterModels` entry, so it draws as its procedural placeholder (its
  palette plus the existing Secret aura). Never reuse another species' mesh: two species would look
  the same on a pad and in a raid. A real mesh follows the F20 rule. The world-builder generates it
  with Studio's `generate_mesh` in the style-bible palette, the asset-librarian adds a LEDGER row,
  the producer approves it, and one line goes into `CritterModels`. That is data, and it is
  optional for the event.

### 3. Atomicity, idempotency, caps
- DataService stays the only writer. Two new non-yielding APIs wrap the pure functions on the
  profile loaded in this server:
  - `DataService.grantEventShards(userId, amount, now, cap) -> number` (the amount granted);
  - `DataService.buyEventItem(userId, event, itemId, now, rolls) -> (Critter?, reason?)`.

  Neither forces a save (`saveNow`). Shards and the bought critter sit in the same profile, so a
  crash loses both together and never one without the other.
- **A buy is one synchronous block, with no yield between check and write.** In order: check
  (`Events.canBuy`), debit `moonShards`, `eventBuys[key] += 1`, add a new critter with a fresh GUID
  uid to `Inventory`. Because nothing yields, two concurrent requests cannot interleave. Afterwards
  EventService calls `IncomeService.refresh(player)`. That push accrues first, then auto-places
  (D-027), as for a stolen critter, so the Glow-factor helper rule holds.
- **Never negative:** the balance must be at least the price. The price comes from Config and must
  be a positive integer. A refused buy writes nothing.
- **Limits:** `limitPerEvent` counts purchases (`eventBuys`), never ownership, so a robbed player
  cannot rebuy. The shop only mints new critters and never takes or returns one.
- **Daily cap** (`dailyShardCap`, 600 per UTC day of the event clock):
  - `grantShards` resets `eventShardsToday` when the day changes and grants
    `min(amount, cap - amount today)`;
  - amounts must be positive integers, or nothing is granted;
  - a capped player does not consume a wisp.
- **Raid shards, once per raidId:** they are granted only when `DataService.countSuccessfulRaid`
  returned a number in `RaidEvents.succeeded`, the existing once-per-raidId gate.

### 4. Remotes (`Net.luau`; `docs/contracts.md` rules)
```lua
export type EventShopRow = { id: string, kind: "egg" | "critter", price: number, speciesId: string?,
	limit: number?, bought: number, tierOdds: { Economy.TierChance }?,
	mutationOdds: { { mutation: Types.Mutation, chance: number } }? }
export type EventState = { active: boolean, shards: number, -- shards always (leftovers)
	eventId: string?, name: string?, endsAt: number?, -- unix s UTC
	shardsToday: number?, dailyCap: number?,
	wispOdds: { { kind: string, chance: number, shards: number } }?, shop: { EventShopRow }?,
	gained: number?, capped: boolean? } -- set on the push that follows a grant
export type EventBuyResult = { ok: boolean, reason: string?, critter: Types.Critter?, shards: number }
```
| Remote | Kind | Args | Limit / 10 s | Server checks |
|---|---|---|---|---|
| `GetEventState` | Request | () -> `EventState?` | 5 | Profile loaded (nil = retry). Odds and prices are built from the same Config rows the rolls use |
| `BuyEventItem` | Request | (itemId) -> `EventBuyResult` | 5 | `itemId` is a string of at most 32 characters matching `^[%w_]+$` and is in the active event's shop; `eventsOn()`; profile loaded. Reasons: `SwitchedOff`, `NoEvent`, `UnknownItem`, `NotEnoughShards`, `Limit`, `NotLoaded`. A bad argument or a rate limit gets `UnknownItem` with no work done |
| `EventChanged` | Push | (`EventState`) | — | To everyone when an event starts or ends, and to one player on join, a grant or a buy |

The client sends only the item id: never a price, an amount, a roll or a position. There is no
wisp remote.

### 5. Server: `Services/EventService` (new; in `Main` `order` after `PurchaseService`)
- **Clock.** Every `tickSeconds`, `want = eventsOn() and Events.activeEvent(config, eventNow())`.
  A `FlagService.onChanged` listener only `task.defer`s a tick (listeners must not yield).
  - Start: snapshot the current value of each Lighting key in the preset, then apply it. Colours
    are hex, converted with `Color3.fromHex`. Only allowlisted keys apply:
    - Lighting: `ClockTime`, `Brightness`, `ExposureCompensation`, `Ambient`, `OutdoorAmbient`,
      `ColorShift_Top`, `ColorShift_Bottom`, `FogColor`, `FogStart`, `FogEnd`;
    - Atmosphere: `Density`, `Offset`, `Color`, `Decay`, `Glare`, `Haze`, applied to an existing
      `Atmosphere` (after a snapshot), or to a created `EventAtmosphere` that is destroyed at the
      end;
    - Sky: `MoonAngularSize`, `StarCount`, on an existing `Sky` only, otherwise warn once.

    Then push `EventChanged` to everyone.
  - End: restore the snapshot exactly, so DenWorldService's values come back. Then despawn the
    wisps and push.
  - Lighting is set instantly, with no tween.
- **Music:** client-side, so it obeys the player's music setting. The client swaps
  `Audio.musicLoop` for `music.id` at `music.volume` while `EventState.active`, and restores it
  after. An id of 0 plays no event music.
- **Wisps:**
  - Every `spawnEverySeconds`, if fewer than `maxAlive` are alive: pick a random free part tagged
    `spawnTag`, roll `Events.rollWisp(odds, rng:NextNumber())` at spawn, and clone
    `ServerStorage.EventAssets.Wisp_<kind>`. If that template is missing, use a neon greybox ball.
  - Each wisp is anchored, with `CanCollide`, `CanTouch` and `CanQuery` all false, sits in
    `workspace.EventWisps`, and is destroyed after `lifetimeSeconds`.
  - Every `pickupCheckSeconds`, a player counts as in range when:
    - their HumanoidRootPart is within `pickupRange` (3D) of the wisp;
    - their Humanoid is alive and their profile is loaded;
    - `RaidService.recentJump(player)` is false (a new read-only export over the existing
      MoveWatch);
    - they are not capped.

    The nearest player in range wins. The wisp is destroyed first, then shards are granted
    (`grantEventShards`), then the push.
- **Raid shards:** `RaidEvents.succeeded(userId, raidId, isRevenge)` gains an argument. Live passes
  `isRevenge` from `RaidService` line 666, async passes `run.isRevenge`. Inside the
  `type(lifetime) == "number"` branch, it calls `EventService.onEscape(userId, raidId, isRevenge)`
  under pcall, found by name like `notifications()`. The grant is `raidShards.revengeEscape` or
  `raidShards.escape`, and only while an event is active.
  - This comes after escrow credits. A `pending` async escape earns none, the same as its
    successful-raid count today.
- **Analytics:** add `"MoonShards"` to the `Analytics.ECONOMY` currency union, with three flows:
  - `WispShards`: Source, Gameplay, sku "Wisp";
  - `RaidShards`: Source, Gameplay, sku "RaidEscape";
  - `EventShop`: Sink, Shop, sku "EventShop".

  The item id goes in the custom event, never in the flow, so a new item needs no code. Custom
  events (listed as extras in `Analytics.spec`, as D-088 did; the designer adds them to
  `design/ANALYTICS.md`):
  - `event_started_seen { hoursSinceStart }`, once per player per session while active;
  - `event_wisp_collected { shards, capped }`;
  - `event_item_bought { kind: egg|critter, price, mutation }`.

  No new funnel.
- **Flag off mid-event:** the next tick ends the event. Wisps despawn with no shards, the Lighting
  is restored, `EventChanged{active=false}` is sent, and `BuyEventItem` answers `SwitchedOff`.
  - A buy already inside its synchronous block has finished.
  - Shards and bought critters are kept.
  - Turning the flag back on inside the window restarts the event on the next tick.
- **Studio:** `ServerStorage.EventTestHook` (a BindableFunction, Studio only) offers:
  - `("grant", userId, n)`, through `grantEventShards`, so the cap applies;
  - `("state", userId)`.

### 6. Pure module `src/Shared/Events.luau` (`--!strict`, no services, `now` and rolls passed in)
- `activeEvent(config, now) -> Event?`: the first row with `startsAt <= now < endsAt`. A window that
  is non-numeric, NaN, 0/0, reversed or longer than `maxWindowSeconds` counts as off.
- `withWindow(event, startsAt, endsAt) -> Event`: a frozen copy.
- `rollWisp(odds, roll)`, `rollMutation(odds, roll)`: a cumulative pick. A roll that is NaN or
  outside [0, 1) is clamped into range.
- `shards(profile)`, `bought(profile, eventId, itemId)`, `shardsToday(profile, now)`.
- `grantShards(profile, amount, now, cap) -> number`.
- `canBuy(profile, event, itemId, now) -> (boolean, reason?)`.
- `buy(profile, event, itemId, now, rolls) -> (Critter?, reason?)`, where
  `rolls = { uid, tierRoll, speciesRoll, mutationRoll, maxTier }`.
  - Egg: `Economy.rollTierUpTo` and `rollSpecies` (normal odds), plus `rollMutation`.
  - Critter: the item's `speciesId`, which must exist and be `eventOnly`, with mutation "None".
- `state(profile, event?, now, config) -> Net.EventState`: also the panel's odds source.
- `validateConfig(config) -> { string }`: the errors `Config.spec` asserts empty.

Specs:
- `tests/specs/Events.spec.luau`:
  - window edges (end exclusive), bad windows and the first-of-two rule;
  - odds sum to 1 (±1e-9) for every Config event, the roll boundaries (0, 0.75, 0.95, 1-ε, NaN,
    -1), and 100k seeded rolls within ±1% of each weight;
  - the cap: partial grant at the edge, reset at UTC midnight, never above the cap;
  - NaN, negative, inf and fractional amounts grant 0 and write nothing;
  - corrupt stored values read as 0;
  - buy: an exact balance succeeds, one short is refused, the second Mew hits `Limit` even after
    the first is removed from the profile, a uid collision is refused, a closed window is refused;
  - a refused buy leaves the profile deep-equal to before;
  - a Moon Egg never yields an `eventOnly` species or a tier above `eggMaxTier`;
  - an old save without the fields works;
  - a seeded run of 1,000 random grant and buy sequences: the balance is never negative or NaN,
    and granted equals spent plus held.
- `Config.spec`:
  - `validateConfig` is empty;
  - ids match `^[a-z0-9_]+$` (at most 32 characters) and are unique;
  - prices and shard values are positive integers;
  - mutation names are valid;
  - Lighting keys are allowlisted and their hex colours parse;
  - every non-zero `music.id` is in an `assets/LEDGER.md` row marked approved (read with `@lune/fs`).
- `tests/specs/EventServiceSource.spec.luau`:
  - EventService never assigns `moonShards`, `eventBuys` or `eventShardsToday`, and never calls
    `Events.buy` or `grantShards` directly (DataService only);
  - it never contains `Config.Flags`;
  - every `GetAttribute` sits inside an `IsStudio()` branch;
  - it creates no Remote, and `Net` has no wisp or pickup name;
  - `PurchaseService` never mentions shards (shards are earn-only);
  - the `onEscape` call sits inside the `lifetime` number branch of `RaidEvents.succeeded`.

### 7. Sim rule
Add a scenario `event-secret-day9` to `tools/sim/economy.luau`. It needs a new scenario field
`grants = { { day = 9, speciesId = "midnight_mew" } }`, added to Inventory at that day's first
session, then the sim's own `arrange`. The report prints the median first-rebirth day for this
scenario next to `current`, and `LOWER THE EVENT SECRET GLOW/S` when it is below 12. The scripter runs it before
the window opens. If it flags, the producer lowers the Secret row's `glowPerSecond` (data only, not
below 3,001) and records it in `DECISIONS.md`. The shard price is not the lever: the sim grants at a fixed day.

### 8. Contracts, exploits, UI and world
**`docs/contracts.md`, in the same commit, with a `reviewer` pass:**
- Kill-switch table: add the `events` row.
- Phase 2 profile fields table: add the three fields, their defaults and the `Events` helpers.
- `Net`: the three types and remotes with their limits.
- New sections for `Config.Events` (shape, allowlists, `validateConfig`) and the Studio
  attributes `StudioEvents`, `StudioEventOpen`, `StudioEventSeconds`, `StudioEventNow` and
  `EventTestHook`.
- `RaidEvents.succeeded`'s new argument.
- `RaidService.recentJump`.
- The MoonShards economy flows.
- The new `DataService` APIs.

Once F23 is built, update this file's Server modules, Pure logic and Kill switches tables.

**Exploit surface (rows to add above):**

| A cheating client could try | Guard |
|---|---|
| Send a price, amount or other event's item to `BuyEventItem` | Only an id is read, pattern-checked, and looked up in the server's active event; price from Config |
| Spam buys to beat the limit or go negative | Synchronous check-and-write in DataService; `eventBuys` counts purchases; `Net.Limits` 5 |
| Teleport or speed to wisps | Server range check, `recentJump` refusal, max 6 alive, 600/day cap on the profile |
| Fake a pickup | No remote exists; pickup is server-side only |
| Server-hop to farm wisps | The daily cap lives on the profile, not the server |
| Get robbed of the Mew and rebuy it, or buy a stolen critter back | Limit counts purchases; the shop only mints new critters |
| Re-fire an escape for raid shards | Once per raidId through `countSuccessfulRaid` |
| Change the local clock or Lighting | The server clock decides; client Lighting is cosmetic |
| Datamine the dates or odds | Public by design; nothing secret in `src/Shared` |

**Client UI** (`ui-builder`, `Client/Controllers/EventController`):
- A HUD event button only while `active`. It must keep the bottom corners and top left clear
  (HudLayout rules).
- The panel shows:
  - the event name and the end time (local time plus a countdown from `endsAt`);
  - the shard balance and today's amount out of the cap;
  - the wisp odds table and, on the Moon Egg row, the tier odds and the mutation odds (both
    tables, from `EventState`);
  - shop rows with price, `bought/limit` and the buy button;
  - the refusal reason in plain words.
- A "+N Moon Shards" toast from `gained`, and a one-time "daily cap reached" when `capped`.
- Scale sizing; a phone-size screenshot is required evidence.

**World** (`world-builder`, through MCP):
- Script-free `ServerStorage.EventAssets.Wisp_Faint`, `Wisp_Bright` and `Wisp_Haunted` (neon
  sphere, PointLight, built-in particles; approved assets only).
- Make sure `Lighting` has a `Sky`.
- `WispSpawn` markers: `buildWorld` destroys and rebuilds `workspace.World`, so parts tagged in
  Studio there would vanish. DenWorldService builds 6 invisible markers (anchored, no collide,
  touch or query) tagged `WispSpawn`, at hover height on the plaza, from a pure `Plots.wispSpots()`.
  A Plots.spec checks that every spot is inside `plazaRadius` and at least 6 studs from
  `PlazaSpawn`. Any other part tagged `WispSpawn` also counts. With no markers, no wisps spawn and
  one warning is logged.

**Studio scenarios** (`tests/SCENARIOS.md`; one client, `StudioMemoryProfiles = true`):
1. Committed flag, no attributes: no Lighting change; `BuyEventItem` gets `SwitchedOff`.
2. `StudioEvents` plus `StudioEventOpen`: the preset applies, wisps spawn on markers, a walk-through
   pays shards, and the toast shows.
3. `StudioFlagOff_events` mid-event: wisps gone, Lighting restored to DenWorldService's values,
   shop refused, shards kept. Clear it and the event resumes.
4. `EventTestHook` grant 400: buy the Mew (Inventory, then a pad), then a second buy gets `Limit`.
   Grant 60 and buy a Moon Egg: the mutation shows on the name tag.
5. `StudioEventNow` at 23:59:30 UTC: reach the cap, cross midnight, and the cap resets.
6. A TestHook stand-in den live steal while active gives +5.
7. The panel at phone size.

Deferred to the end-of-phase multiplayer test: revenge +8, a stolen Mew moving through escrow, and
two players racing for one wisp.

### Decisions for the producer
1. `WispSpawn` markers are built by DenWorldService, not placed by the world-builder, because the
   world is rebuilt from code (the GDD said "tags on plaza parts").
2. The Mew uses its placeholder plus the Secret aura until a generated mesh is approved. It never
   borrows another species' mesh.
3. A `pending` async escape earns no raid shards, matching the successful-raid count.
4. A capped player does not consume a wisp. On a tie, the nearest player in range wins.
5. Lighting is applied instantly (no tween), plus an optional `sky` key for the moon (an addition
   to the GDD sketch).
6. There is no new funnel. The three custom events carry no event id (one event runs at a time),
   and the item id is not an economy sku.
7. Buys do not force a save. Shards and the critter share one profile save.
8. `BuyEventItem` and `GetEventState` are limited to 5 per 10 s.
9. `Config.Purchases.currentEventId` stays `""`, and the event pass is not wired to `Events`
   (id 0, no cosmetics).
10. The Mew and Moon Egg critters are normal: tradeable flag unset, stealable, vault-protected.

## Never verified
Collected from `docs/archive/progress.md`. Each is a scenario in `tests/SCENARIOS.md`.
- Anything with two or more real clients: live stealing between two players, den ownership
  across players, gear against another player, a four-client session.
- Two servers: the session-lock kick, live revenge across servers.
- Real Robux purchases, a real notification send, the opt-in prompt's return value.
- Any screen at phone size.
