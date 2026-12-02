# Contracts

The shared shapes and rules every agent builds against. Source files are the truth; the
reasons behind each rule live in `docs/decisions-log.md` (cited as D-0xx), not here. Read the
sections for what you touch. Update this page in the same commit as any contract change.

## Files

| File | Contract |
| --- | --- |
| `src/Shared/Types.luau` | Every persisted and shared type |
| `src/Shared/Net.luau` | Remote names, payloads, rate limits |
| `src/Shared/Config.luau` | Every tuning knob |
| `src/Shared/Data/Critters.luau` | Species ids and stats (ids are permanent) |

## Persisted data

| Key | Type | Written by | Notes |
| --- | --- | --- | --- |
| Profile per user | `PlayerProfile` | DataService only: its sessions, or `updateOffline` while no server holds the key (P1.1) | Others send messages (`sendMessage`) |
| Snapshot per user | `DenSnapshot` | SnapshotService | Never includes vault critters. DataStore `DenSnapshots`, key `Snapshot_<userId>` |
| Escrow per raidId | `EscrowRecord` | EscrowService | Write-once create, then state moves forward only |
| Open escrows per user | `EscrowOpenIndex` | EscrowService | Both raider and defender; added before the record, removed once terminal |
| Replay per raidId | `Replay.encode` string in a record | ReplayStore (raid) | DataStore `RaidReplays`; 7-day lifetime; see Replays |

Profile storage: ProfileStore store `PlayerProfiles`, key `Player_<userId>` (`DataService.luau`).

Optional `PlayerProfile.raidLogSeenAt` (unix seconds): when the player last opened their raid
log, written by DataService when `GetRaidLog` is answered with `markSeen == true`. Missing = never; no migration.
`DataService.markRaidLogSeen(userId, now)` writes it: server `os.time()` only, forward only, a
non-finite `now` is ignored, and only on a profile loaded in that server (`Profile.markRaidLogSeen`).
It never changes the `RaidLogSeenAt` attribute, which keeps its load-time value all session.

Studio-only memory and test profiles (decision D-019, details in `DataService.luau`):

- **Memory switch.** Setting the boolean attribute `StudioMemoryProfiles` on `ServerStorage` to
  `true` before pressing Play runs every profile from ProfileStore's mock store, in memory, even
  with Studio API access on. `DataService.persistence()` is then `"Memory"`, so escrow records
  stay in memory too, and nothing is saved. It is read once at start and only when
  `RunService:IsStudio()`; missing or `false` means normal saving. It is a developer setting on
  a server-only service, not a replicated attribute: clients can neither see nor set it.
- **Test profiles.** `DataService.loadTestProfile(userId, profile)` holds a fake in-memory
  profile for RaidService's single-client test hook. It works only in Studio with memory
  persistence, and only for reserved ids (`Profile.isTestUserId`: whole numbers <=
  -1,000,000, clear of real accounts and of Studio Local Server players -1, -2, ...). It is
  never saved, and `saveNow` on it confirms at once. `releaseTestProfile(userId)` works like a
  leave (`onProfileReleasing` runs), and it refuses while an escrow for that id is still open,
  or when EscrowService has not registered its release guard (fail closed).
- **Test sessions** (P1.10d). `DataService.loadTestSession(userId)` starts a real ProfileStore
  session on `Player_<userId>` for a test id (`Profile.isTestUserId`), held by this server and
  saved like a player's, so escrow credits, saves, recovers and sweeps it exactly as a player
  loaded here; it has no Player, den or client. Allowed only when `RunService:IsStudio()`, the
  boolean ServerStorage attribute `StudioTestSessions` is `true` (read on each call) and
  `persistence()` is `"DataStore"`; anything else errors before anything is held (Memory mode
  uses test profiles instead, so the two never meet). `releaseTestSession(userId)` is a leave
  (no escrow guard; recovery finishes an open transfer on the next load) and waits up to 10 s
  for the final save; ProfileStore's BindToClose releases it on stop. Its saves are real: delete
  the `Player_<testId>` (and their `Escrow_`/`Open_`) keys in the Data Stores manager after a
  soak. `ServerStorage.DataTestHook` (Studio only, same switch and id checks) wraps it:
  `"load"`, `"seed"` (an accrue through the Glow-factor helper, then Common critters on free pads
  plus stored Glow, then a confirmed save; refused while no helper is registered, P2.8b),
  `"show"` and `"release"`. Soak and test raids use test ids against test ids only; never a
  test id against a real account in DataStore mode (it would really move that player's critter).
- **Save-failure hooks** (F01, boolean ServerStorage attributes, read only when
  `RunService:IsStudio()`; a live server never reads them). `StudioFailNextLoad = true`: the next
  player load in `onPlayerAdded` behaves as if `StartSessionAsync` errored (warns, kicks with
  `MESSAGE_LOAD_FAILED`, no session or profile exists), logs
  `[DataService] STUDIO TEST HOOK: StudioFailNextLoad injected a load failure for <userId>`, and the
  attribute clears itself after that one use. `StudioSaveNow = true`: calls `:Save()` once on every
  active held session (players and test sessions), logs `STUDIO TEST HOOK: StudioSaveNow saving N
  held session(s)`, and clears itself. If another server holds the lock, that save ends the session
  without writing (ProfileStore only edits data while `MetaData.ActiveSession` is this server's
  JobId and `SessionLoadCount` matches), and a player is kicked with `MESSAGE_SESSION_LOST`.
- **Escrow playtest switches** (P1.1, ServerStorage attributes, read only when
  `RunService:IsStudio()`): `StudioAsyncRaids = true` makes `StudioFlags.asyncRaidsOn()` (`src/Server/StudioFlags.luau`) true, so
  `EscrowService.canStartTransfer`, `GetRaidTargets`, `AsyncRaid.startRaid`, live revenge and the live-grab
  kill switch all count `asyncRaids` as on (the master `raids` switch still applies; never outside Studio), and
  `StudioEscrowPause = "<checkpoint>"` (an Escrow checkpoint name such as `"deliveredDebit"`)
  holds any escrow drive at that step, so a playtest can stop the server mid-transfer.
  Clearing the attribute resumes the drive; the server closing, or 2 minutes, stops it with an
  error instead, so the paused step is never finished from that server and recovery finishes it
  on the next load (#114). A live server never reads either.
- **Client UI test switches** (F15 fix 1, ReplicatedStorage attributes, read only when `RunService:IsStudio()` by
  `Theme.studioFlag`; a live server never reads them): `StudioInputMode = "PC" | "Gamepad"` forces the input kind
  (HUD mode, key caps, pad glyphs; the HUD layout is chosen at client load, so set it before Play; glyphs follow live),
  `StudioReduceMotion = true` forces Reduce Motion in the running client.

Profile writes outside a session (P1.1): `DataService.updateOffline` runs one `UpdateAsync` on
`Player_<userId>` that lands only while ProfileStore's `MetaData.ActiveSession` is empty, runs
`Profile.prepare` on the data first, and keeps ProfileStore's metadata, message queue, `UserIds`
and `RobloxMetaData`. It never takes a session lock (so it never makes a server release and kick
its player). Messages (`DataService.sendMessage`) are `{ topic, data }` tables in ProfileStore's
queue in the same key; `DataService.onMessage(topic, fn)` receives them where the profile is
loaded. Topics: `EscrowDebit` with `data = { raidId }`, a wake-up for an async debit, and
`EscrowCredit` with `data = { raidId }`, sent by a server that saved a record Debited when the
raider is not loaded there; the raider's server clears its parked/retry state for the raid and
drives it (the escrow record decides; repeats and late ones change nothing).

**Never change the store name or the key format.** ProfileStore would find no save under the
new name and hand every player a fresh template. Everyone silently starts over: the old saves
still exist, but nothing reads them. The same applies to `EscrowRecords` and its keys below,
where a rename would strand every transfer in flight.

Escrow storage: DataStore `EscrowRecords`. Every write stores the userIds the key is about
(both parties for a record, the owner for an index; decision D-008, for erasure tooling). Only
accounts are named: a negative id (a Studio test id or Local Server player) is left off, as
ProfileStore does, so a live write names exactly its parties.

- `Escrow_<raidId>`: the `EscrowRecord`. raidId is at most `Config.Escrow.maxRaidIdLength` (43)
  characters, so the key fits DataStore's 50. Forward-only is enforced by `Escrow.canReplace`
  inside every `UpdateAsync`.
- `Open_<userId>`: that player's `EscrowOpenIndex` (`{ [raidId]: { role, createdAt } }`), for the
  raider and the defender alike. An entry with no record is removed only once it is older than
  15 minutes (its create may still be in progress). Re-adding a listed raid (a retry) moves its
  `createdAt` forward, never back (`Escrow.indexAdd`), so the retry is protected too.
- When `DataService.persistence() == "Memory"` (Studio without API access, or the Studio memory
  switch above) both live in server memory, like profiles do. Profiles and escrow always share
  one mode: a saved profile never holds an escrow entry that only memory knew.
  `persistence()` is `nil` until `DataService.start()` has read the memory switch (and while
  ProfileStore is still checking access). EscrowService takes its mode once, from the first
  non-nil answer, and reads or writes nothing before that, so the shared mode holds whatever
  order services start in.

### Phase 2 profile fields (C6, decision D-059)

All optional on `PlayerProfile`: a missing field means its default, so saves from before Phase 2
load unchanged, with no migration and no `SCHEMA_VERSION` bump (`Profile.spec` checks an old
save). Read and write them only through the `Profile` helpers named below: readers turn a corrupt
saved value into the default, writers refuse bad input (writing nothing) and return whether they
wrote, and `now` is always the server's `os.time()`. Nothing yields. A service changes them on a
profile loaded in its own server (`DataService.getProfile`), never on another server's player.

| Field | Type | Missing means | Helpers | Task |
| --- | --- | --- | --- | --- |
| `settings` | `PlayerSettings?` (`musicVolume`, `sfxVolume`: 0-1 in 0.01 steps; `reducedMotion`) | `Profile.SETTINGS_DEFAULTS`: 0.6, 0.8, false (the client's defaults) | `settingsOf`, `cleanSettings(request)`, `applySettings(profile, request)` | P2.5 |
| `onboarding` | `OnboardingState?` (`step`: steps of `ONBOARDING_STEPS` done, 0-6; `completedAt?`) | complete (an old save) | `ONBOARDING_STEPS`, `onboardingStepIndex`, `isOnboardingComplete`, `onboardingStep`, `onboardingStatus`, `advanceOnboardingTo` (server events), `acknowledgeOnboarding` (client acks), `completeOnboarding`; low-level `advanceOnboarding` | P2.6 |
| `successfulRaids` | `number?` | 0 | `successfulRaids`, `countSuccessfulRaid`; once per raidId: `newCountedRaids`, `countSuccessfulRaidOnce`, `COUNTED_RAIDS_MAX` (32), below | P2.7, P2.9, C6c |
| `gear` | `{ [GearId]: number }?` | level 0 (not owned) | `GEAR_IDS`, `isGearId`, `gearLevel`, `setGearLevel` | P2.10 |
| `receipts` | `{ [string]: PurchaseReceipt }?` (`productId`, `at`) | none granted | `hasReceipt`, `recordReceipt`, `MAX_RECEIPTS` (100) | P2.8 |
| `eventPasses` | `{ [string]: number }?` (event id -> granted at) | none owned | `hasEventPass`, `grantEventPass` | P2.8 |
| `accessories` | `{ [string]: number }?` (accessory id -> count) | none owned | `accessoryCount`, `grantAccessory` | P2.8 |
| `moonShards` | `number?` (the night event wallet; whole number >= 0) | 0 | `Events.shards`; written only by `DataService.grantEventShards` / `buyEventItem` | F23 |
| `eventBuys` | `{ [string]: number }?` (`"<eventId>/<itemId>"` -> purchases made) | none | `Events.bought` | F23 |
| `eventShardsToday` | `{ day: number, amount: number }?` (`day` = `floor(now / 86400)`, UTC) | none | `Events.shardsToday` | F23 |

- **Onboarding.** `Profile.new` (the ProfileStore template) is the only place that sets a Phase 2
  field: `onboarding = { step = 0 }`, so a new save starts it. `step` counts the steps of
  `Profile.ONBOARDING_STEPS` done, in order (C6b, below); `ONBOARDING_LAST_STEP` (6) is all of
  them. Steps only move forward, reaching the last sets `completedAt`, and `completeOnboarding` is
  a skip that keeps the step reached. DataService must never reconcile the template into an
  existing save (ProfileStore's `Reconcile`; a source test checks): that would send every existing
  player through onboarding.
- **Settings.** `cleanSettings` takes the client's table as untrusted: all three settings must be
  there with the right types and finite volumes (clamped to 0..1, rounded to 0.01), or the whole
  request is refused; any other key is ignored and never read. `applySettings` saves the cleaned
  three, replacing what was saved. A key never set reads as its default.
- **Successful raids.** The lifetime count of raids and live steals the player escaped from,
  counted once per raid by the raider's own server (`countSuccessfulRaid` returns the new count;
  1 is the first, the notification opt-in trigger). Old saves start at 0. Raid counts it
  (`Raid/RaidEvents.succeeded`, P2.6r) after a live escape that moved the critter and after an
  async escape whose loot is credited (not while `pending`), through
  `DataService.countSuccessfulRaid(userId, raidId) -> number?` (data's API, idempotent per raidId;
  until it exists the count is skipped), after the raider's `RaidEnded` push, then calls `NotificationService.onSuccessfulRaid(player, count)`. The tutorial den
  steal is never counted: the opt-in prompt follows the first real raid (Appendix C step 7).
- **Receipts.** The ProcessReceipt idempotency rule: grant only when `recordReceipt(profile,
  PurchaseId, productId, now)` returns true, in the same step with no yield between, then confirm
  the save (`DataService.saveNow`) before returning `PurchaseGranted`. false on an existing
  PurchaseId is a redelivery: grant nothing, confirm the save, return `PurchaseGranted`. Roblox
  redelivers an ungranted receipt later or when the player rejoins, with no documented time limit,
  so the ledger keeps the newest 100 by count, never by age, and never drops the receipt it just
  recorded.
- **Reused, not added.** First join: `createdAt` (stamped by `Profile.prepare` at the first load;
  days since join for `rebirth`). Purchased shield: `shieldUntil` (`RaidRules.applyPurchasedShield`).
  Rebirth vault slots: `vaultSlots`; the vault slot game pass needs no field (ownership is a
  MarketplaceService check). Raid log visits: `raidLogSeenAt`. Appendix C's 30-minute new-player shield is
  derived from `createdAt` and needs no field (async raids are already blocked for 48 hours by
  new-player protection); see Raid onboarding.
- **Not on the profile.** Notification state (daily send slot, pending Glow loss, opt-in prompt
  time) lives in NotificationService's own `NotificationState_v1` DataStore (D-062): the daily cap
  is written by the raider's server for an offline defender, and a profile field would need a
  second cross-server write to the defender's key. The older `notificationPromptedAt` field stays
  in the shape (no removal without a migration), but nothing writes it.

### Counting a successful raid (C6c)

`DataService.countSuccessfulRaid(userId: number, raidId: string) -> number?`, for RaidService
only, at an escape whose loot moved (a live escape whose `transferLive` returned `Committed`, an
async escape credited to the raider), never the tutorial steal. `raidId` is the escrow raidId.

- **Once per raidId.** It counts the raid on the raider's profile loaded in that server
  (`Profile.countSuccessfulRaidOnce`) and returns the new lifetime count (1 = the first), which
  goes to `NotificationService.onSuccessfulRaid`. A raidId already counted (a retried escape)
  counts nothing and returns nil, so the caller never acts on the count twice.
- **nil = nothing counted:** the profile is not loaded in that server, the raidId is not a string
  of 1 to `Config.Escrow.maxRaidIdLength` characters (a call without one included), or it was
  already counted. Never yields or forces a save; the count rides the next autosave or the final
  save.
- **Server memory, not the save.** The counted ids live in DataService's memory
  (`Profile.newCountedRaids`), weakly keyed by the loaded profile table, so a profile's list goes
  with its session and a profile loaded again starts an empty one. Each list keeps the newest
  `Profile.COUNTED_RAIDS_MAX` (32) raidIds. No profile shape change, no migration.
- The un-keyed `Profile.countSuccessfulRaid(profile)` is the low-level increment only; services
  never call it.

### Settings and onboarding remotes (C6b, decisions D-059, D-063)

DataService owns the handlers. Additive only: no profile shape change, no migration. Every request
counts against its `Net.Limits` entry per player (`Shared/RateLimit.luau`: fixed 10 s windows on
the server's `os.clock()`; a bad clock or limit fails closed). Every time saved is the server's
`os.time()`. Nothing here forces a save: changes ride the next autosave or the final save on
leave. Handlers never let an error reach the client.

| Remote | Shape | Limit / 10 s | Rules |
| --- | --- | --- | --- |
| `Net.Requests.GetSettings` | `() -> Net.Settings?` | 3 | `Profile.settingsOf`, defaults filled in. Waits up to 20 s (polling every 0.5 s, one wait per player) for a joining player's profile; nil if it did not load, the player left, or refused |
| `Net.Requests.SaveSettings` | `(Net.Settings) -> boolean` | 3 | `Profile.cleanSettings`: a table with all three fields, finite volumes clamped to 0..1 and rounded to 0.01, a boolean `reducedMotion`; extra keys ignored; NaN, inf, wrong types or a missing field refuse it whole (false, nothing saved). true = saved. Over the limit, the latest valid request is kept (one per player) and applied when the window reopens, or right before the final save if the player leaves first, so the last change is never dropped (at most limit + 1 applies per window) |
| `Net.Requests.GetOnboarding` | `() -> Net.OnboardingStatus?` | 3 | `Profile.onboardingStatus`. Same bounded wait as GetSettings |
| `Net.Requests.AckOnboarding` | `(stepId) -> boolean` | 3 | `Profile.acknowledgeOnboarding`: only a `"Client"` step, and only the next one. true = recorded now, or already behind the player (or onboarding is over); false = refused |
| `Net.Pushes.OnboardingChanged` | `(Net.OnboardingStatus)` | | Sent to the player after every step they complete, by a server event or an ack |
| `Net.Requests.BuyEgg` | `() -> Critter?` | 10 per 10 s | No arguments. The server picks the price and the roll. nil = refused; when Glow is short it first fires `Net.Pushes.EggRefused` with a reason. After the debit, the onboarding `buyEgg` step, analytics, the hatch/place steps and the den push all run inside one `pcall`, so none of them can turn a sale into nil. `EggRefused` says "Collect first" when stored Glow covers the price |
| `Net.Requests.Rebirth` | `() -> (boolean, string?)` | 2 per 10 s | No arguments, so the client sends no amount. IncomeService runs `Economy.applyRebirth` with RaidService's critter lock as `isLocked` (every carried critter and every critter in an escrow that has not settled refuses it), after accruing. Before that it asks `EscrowService.hasOpenEscrow(userId)` (the player's shared `Open_` index plus each entry's record, `Escrow.rebirthBlockers`: only a step this player still owes blocks, i.e. defender with record Pending, raider with record Debited, or a record-less entry younger than 15 min; other entries are ignored with a warn naming the raidId; works across servers; yields; a gate refusal is cached 30 s per player and the cache only short-circuits refusals; a missing critter lock also refuses; registered with `IncomeService.setRebirthGate`). An unreadable index, no registered gate or a request already running for the player refuses with the "home" reason (fail closed), so a double tap rebirths once. true = done: Glow, stored Glow and den level reset (pads back to 6; critters on lost pads go to the bag, then auto-place), critters and gear kept, `rebirths` +1 and `vaultSlots` +1; `DenChanged` follows. false = refused, nothing changed, with a reason from `Economy.rebirthRefusal`: `"Reach den level 50 and own a Legendary first"` (not eligible, including a repeat: den level is 1 after the first) or `"Wait until your critters are home"` (a critter is locked), or `"Checking your den, try again in a moment"` (a second tap while the first is still being checked); no reason for a rate limit or unloaded profile. After success the handler logs `rebirth` and the Glow sink `Rebirth` (banked Glow lost) and DenGlow sink `DenRebirth` (stored Glow lost) inside `pcall`, then asks DataService to save now (`saveNow`, off the request thread; the autosave is the fallback) |
| `Net.Requests.UpgradeDen` | `() -> (boolean, string?)` | 5 per 10 s | No arguments. The server picks the price (`Economy.upgradeCost(profile.denLevel)`), checks banked Glow and debits in one call. true = den level +1. false = refused, nothing spent, with a reason built on the server (`Economy.denUpgradeRefusal`): `"Need N more Glow"` (`N = math.ceil(cost - glow)`) or `"Max level"`; no reason for a rate limit or unloaded profile. Analytics and the den push after success are wrapped in `pcall`, so an error there never turns an upgrade into false |
| `Net.Pushes.EggRefused` | `(reason: string)` | | BuyEgg was refused for lack of Glow: `"Need N more Glow"`, or `"Collect first"` when the den's stored Glow covers the price (`Economy.eggRefusal`). BuyEgg itself still returns nil |

`Net.Settings` is `{ musicVolume, sfxVolume, reducedMotion }`, every field present.
`Net.OnboardingStatus` is `{ step, nextStepId?, complete }`: `step` as saved (all 6 for a save from
before onboarding), `nextStepId` the step to guide next (nil once complete), `complete` true once
finished or skipped, and for every save from before onboarding (show no onboarding).

Onboarding steps, `Profile.ONBOARDING_STEPS` (pure, frozen). `OnboardingState.step` saves how many
are done, so the list is persisted meaning: once shipped, never reorder or remove a step or change
an id; a new step goes at the end.

| # | id | Appendix C | Decided by | Done when |
| --- | --- | --- | --- | --- |
| 1 | `hatch` | 1 | Server | The free first egg hatched |
| 2 | `place` | 2 | Server | The player put a critter on a pad |
| 3 | `collect` | 2 | Server | The player banked den Glow |
| 4 | `buyEgg` | 3 | Server | The player bought an egg with Glow |
| 5 | `stealHome` | 4-5 | Server | A stolen critter reached the player's profile (the guided steal's escape) |
| 6 | `raidLogTip` | 5 | Client | The player dismissed the one-line raid log explanation |

Appendix C line 6 (the 30-minute shield) needs no saved state (from `createdAt`; raid's P2.6r, see
Raid onboarding) and
line 7 (notification opt-in) is not onboarding.

- **Server events.** Services call `DataService.advanceOnboarding(userId, stepId)` after the real
  event succeeded, with a `"Server"` step id they choose, never anything a client sent. It runs
  `Profile.advanceOnboardingTo` at `os.time()`: forward only, it may jump over earlier steps (the
  player is past them), and it never restarts a finished or skipped onboarding (every save from
  before onboarding counts as finished). A repeat or a passed step changes nothing. It never
  yields or saves, pushes `OnboardingChanged` when it wrote, does nothing for a profile not loaded
  in that server, and returns whether it wrote.
- **Client acknowledgements.** Only `"Client"` steps, only the next one, through `AckOnboarding`.
  The client can never skip ahead or complete a server step.
- **Onboarding egg price** (D-070, P2.6f). See Eggs: while `nextStepId` is `buyEgg`, a paid egg
  costs `Config.Onboarding.buyEggPrice`, and buying it completes `buyEgg`, so once per player.

## Analytics (P2.9, D-059)

Schema: `src/Shared/Analytics.luau` (pure, tested in `Analytics.spec`). Sender:
`src/Server/Services/AnalyticsService.luau`, the only code that calls Roblox's AnalyticsService
(a source guard checks). Nothing new is persisted; no Types, Net or Config change.

- **Calls** (server only, never yield or throw, return whether logged):
  `AnalyticsService.track(playerOrUserId, event, fields)`,
  `AnalyticsService.step(playerOrUserId, "RaidFlow", "TargetPicked")` (the one funnel step with no
  event), `AnalyticsService.economy(playerOrUserId, flowId, amount, endingBalance)`, and
  `AnalyticsService.trackNotification(event, fields)` for NotificationService's `track`. A userId
  must be a player in this server: Roblox logs every event on a Player.
- **Fields are closed.** `Analytics.validate` refuses an unknown event or field, a missing field, a
  wrong type, a string outside its enum (`product` is one: `Analytics.PRODUCTS`, the
  `Config.Purchases` pass and product keys plus `unknown`, built at load), and NaN, infinite, negative, out-of-range or non-whole numbers. No
  field carries a user id, a name, a raidId or player-typed text; the Player is the only identity.
- **Shape on the wire.** One number (`value`) and at most three custom fields
  (`CustomField01..03`), rendered `"<Label> - <value>"`; numbers shown in a field are bucketed so no
  event passes Roblox's 8,000 combinations (the spec checks every event).
- **Funnels.** Onboarding (Roblox one-time onboarding funnel, accounts under 7 days from
  `createdAt`): Join, FirstHatch, FirstCollect, FirstSteal, FirstRaid. RaidFlow (recurring, one
  funnel session per portal trip): Portal, TargetPicked, RaidStarted, Escaped. Steps come from
  events (`Analytics.funnelSteps`), so callers fire only the event. `onboarding_step` completes a
  funnel step by onboarding step id (`Analytics.ONBOARDING_FUNNEL`): `hatch` FirstHatch, `collect`
  FirstCollect, `stealHome` FirstSteal; FirstRaid comes only from an Async `raid_started`.
- **Onboarding steps are Profile's.** `onboarding_step`'s range (1 to `ONBOARDING_LAST_STEP`), its
  step labels (`"<n> <id>"`, e.g. `Step - 3 collect`) and the funnel mapping are derived from
  `Profile.ONBOARDING_STEPS`, so a new onboarding step needs no Analytics edit (`Analytics.spec`
  fails if a mapped id is not a step).
- **Economy.** Currencies `Glow` (banked) and `DenGlow` (stored). Flow ids in `Analytics.ECONOMY`;
  amount > 0, endingBalance >= 0 (the balance of that currency after the change). Raids balance:
  every debit that took Glow, Live or Async, logs a `DenRaided` sink on the defender when they are
  in the server that saved it, and the credit a `RaidLoot` source on the raider when they are
  (EscrowService, after the record save, fire-and-forget).
- **Budget.** Per player, two buckets (`Analytics.take`), together 20 a minute, under Roblox's
  120 + 20 x CCU per minute: events and funnel steps a burst of 20 then 10 a minute; economy events
  their own bucket, a burst of 10 then 10 a minute (auto-collect alone logs 6 flows a minute) (`Analytics.newEconomyBudget`), so cheap events
  cannot starve them. `session_end` and `purchase` skip both. `AnalyticsService.droppedCount()`
  counts budget drops; `noPlayerCount()` counts events for a player not in this server.
- **Offline defenders.** `raided_offline` and a revenge `notification_sent` are logged on the
  raider when the defender is not in the server (`attributedTo` `Raider`; `LossReport.raiderUserId`).
  The `DenRaided` sink is not: the defender's balance is unknown there, so it is skipped.
- **Studio.** Roblox records nothing from Studio. Set the ServerStorage boolean attribute
  `StudioAnalyticsLog` to `true` to make the server call the API and print every accepted call
  (`[Analytics] ...`); without it Studio sends and prints nothing. Refusals always warn.

| Event | Fields (value first) | Fired by |
| --- | --- | --- |
| `onboarding_step` | secondsSinceJoin (from `createdAt`); step 1-6 (`Profile.ONBOARDING_STEPS`) | DataService, once per step completed by an advance (a server event or an ack; a jump logs each step passed) |
| `egg_bought` | price; tier, denLevel | economy |
| `critter_placed` | (count); tier, placement | economy |
| `glow_collected` | amount; storageFill (stored / cap before the collect) | economy |
| `raid_portal_opened` | targetsOffered; revengeAvailable | matchmaking (GetRaidTargets) |
| `raid_started` | targetPower; mode `Async`/`Live`, revenge | raid |
| `raid_ended` | glow; escaped, tierTaken (tier or `None`), durationSeconds, mode | raid |
| `raided_offline` | glowLost; tierLost, revenge, attributedTo | EscrowService, Async debit saved that moved a critter or Glow |
| `raid_log_opened` | entriesSinceLastVisit | DataService.markRaidLogSeen |
| `revenge_started` | hoursSinceRaided; fromNotification, mode | raid |
| `notification_sent` | (count); category, result `Sent`/`Throttled`/`Capped`, attributedTo `Defender`/`Raider` | notifications |
| `notification_join` | (count); category | notifications |
| `optin_prompted` / `optin_result` | (count); trigger / accepted | notifications. `accepted` is an upper bound (the client reads `CanPromptOptInAsync() == false` after the prompt, so a throttled player also counts); the true opt-in rate needs Open Cloud send results (not built) |
| `purchase` | price (Robux; the receipt's CurrencySpent when present); product (server key) | economy (PurchaseService) |
| `purchase_refused` | (count); product (server key or `unknown`), reason `off`/`product`/`restricted`/`policy_unknown`/`cap`/`owned`/`event`/`other` | PurchaseService, a receipt canGrant refused (not in Appendix A; row in design/ANALYTICS.md) |
| `rebirth` | count; daysSinceJoin (from `createdAt`) | economy |
| `session_end` | sessionSeconds; raids (started), steals (escapes with a critter) | DataService / AnalyticsService on leave |

Raid's moments (P2.6r, `Raid/RaidEvents.luau`): `raid_started` when a live carry starts (the grab
hold completed; `targetPower` = `Matchmaking.denPower` of the owner's den) or when an async raider
lands in the pocket (the snapshot's power), with `revenge_started` at the same moment for a
revenge (`hoursSinceRaided` from the revenge token, `fromNotification` = the join's launch raidId
is that token); `raid_ended` at every live drop or escape (`escaped` only when the critter moved)
and every async end (`escaped` when credited or `pending`; tier and Glow are escrow's answer).
`RaidFlow.TargetPicked` is logged for every well-formed `StartRaid`. Onboarding `FirstRaid` follows
from an async `raid_started`. The tutorial den logs no raid event.

`raided_offline` is logged on the defender when they are in the server that saved the debit,
otherwise on the raider (`attributedTo = "Raider"`), since a profile no server holds has no Player.

Economy call points (P2.8c): IncomeService logs `egg_bought` (price 0 for the rescue egg),
`critter_placed` (PlaceCritter only, not auto-placement) and `glow_collected` (player collects; the
auto-collect pass logs only its economy flows, to spare the per-player budget). PurchaseService
logs `purchase` once per first grant of a receipt (never a redelivery) and once per pass purchase
MarketplaceService confirms. Economy flows: Glow source `Collect`; Glow sinks `Egg`, `DenUpgrade`,
`GearUpgrade`; DenGlow source `DenOfflineIncome` (the offline gap, when the first accrue of a load
pays it) and `DenIncome` (online income summed inside the Glow-factor helper and logged before each
collect and at the leave, not per accrue); DenGlow sink `DenCollect`. `RaidLoot` and `DenRaided`
are EscrowService's. IncomeService logs `rebirth` (count, days since join) and the Glow sink `Rebirth`
(banked Glow lost) and the DenGlow sink `DenRebirth` (den-stored Glow lost) once per rebirth (F25); a zero amount logs nothing.
Night events (F23) add the `MoonShards` currency and three flows; see Night events.

## Notification opt-in remotes (P2.7c, D-059)

`ExperienceNotificationService:PromptOptIn` is client-only, so NotificationService (created even
when `Flags.notifications` is off, so clients can `WaitForChild` them; inert while off) owns two
additive remotes in `ReplicatedStorage.Remotes`:

| Remote | Shape | Limit / 10 s | Rules |
| --- | --- | --- | --- |
| `Net.Pushes.PromptNotificationOptIn` | RemoteEvent, no payload | | Sent to the raider right after their first successful raid when the 30-day rule allows. At most one pending per player. The client checks `CanPromptOptInAsync`, calls `PromptOptIn`, then reports |
| `Net.Pushes.OpenRevenge` | RemoteEvent `(raidId: string)` | | Sent once after the profile loads when the join's `LaunchData` is `revenge:<raidId>` AND that player's own profile still holds the live revenge token (`NotificationService.checkLaunch`: not spent, not expired, pair limit). Forged, stale, someone else's or malformed data sends nothing (a `warn` for a revenge-shaped one). The client opens the revenge screen for that raid; the revenge itself still goes through `JoinRevengeServer`, which checks again. The block lists are not applied at launch (the log opens; the Revenge tap is refused as `Unavailable` if blocked). `notification_join` is logged here, after the check passes, once per join. Only while `Flags.notifications` is on |
| `Net.Requests.ReportOptInResult` | RemoteEvent `({ shown: boolean, accepted: boolean })` | 3 | Accepted only while a push is pending for that player (cleared on use or leave). `NotificationRules.cleanOptInReport`: both booleans, `accepted` needs `shown`; malformed is ignored and the prompt stays pending. `shown = true` saves `promptedAt` (30-day clock) and logs `optin_result`; `shown = false` clears the pending prompt, saves nothing |

`optin_prompted` is logged at the push. Nothing new is persisted.

## Money model

- `stored`: Glow in the den. Accrues lazily. Stealable (25% per raid, capped by what is there).
- `glow`: banked Glow. Never stealable. Loot lands here (safe once home).
- Always `Economy.accrue` before changing placements or den level.
- **Earned.** One critter earns its species base × mutation × placement × rebirth Glow per
  second (`Economy.critterRate`). Placement is 1 on a Pad, `Config.Income.vaultMultiplier` in
  the Vault, and 0 as a Guard or in Inventory. A den earns the sum (`Economy.denRate`).
  Robux-linked boosts (D-030, D-032) multiply what is earned:
  earned = base × mutation × placement × rebirth × factor. The factor is
  `Economy.glowBoostFactor(...)` (see Robux-linked Glow multipliers), and it applies only
  through `Economy.accrue(profile, now, factor?)` and `Economy.collect(profile, now, factor?)`.
- **The factor is clamped.** It defaults to 1. A factor outside
  `[1, Economy.maxGlowBoostFactor()]` (1 + `vipGlowBonus` + `lanternNightGlowBonus`, so 2.0 at
  launch) counts as 1: nil, 0, negatives, NaN, inf, 1e300. So a bad value can never remove
  Glow, stop earning, or pay more than every boost together.
- **Cap rule.** The storage cap never uses the factor. It is the unboosted
  `denRate(profile) × storageCapSeconds(denLevel)` (`Economy.storageCap`). A boost fills
  storage faster, never deeper, so a boost ending never leaves stored Glow above the cap and
  nothing is clawed back. Accrue never removes Glow already stored, even if the cap shrank.
- **Timing rule.** Treat the factor like the rate: always call
  `Economy.accrue(profile, now, oldFactor)` before the factor changes. That covers Lantern
  Night starting or ending, VIP ownership becoming known (or bought mid-session), the
  PolicyService result arriving, and the player joining or leaving a server with an active
  Lantern Night. Accrual pays one factor for the whole elapsed period, so a late accrue at the
  new factor would boost (or un-boost) time already earned. Economy functions that accrue
  internally (`place`, `autoPlace`, `upgradeDen`, `buyEgg`, and `collect` without a factor)
  use factor 1. A server running a boost therefore accrues with the factor first, and their
  internal accrue is then a no-op because no time has passed.
- **A NaN `now` changes nothing.** `accrue` returns 0 and leaves `stored` and
  `storedUpdatedAt` as they were.
- `Net.DenState.ratePerSecond` and `storageCap` are unboosted (`denRate`, `storageCap`).
  Showing a boosted rate would be a contract change.
- `Net.DenState.canRebirth` and `nextRebirthMultiplier` (F25, additive): `Economy.canRebirth(profile)` (den level `Config.Economy.maxDenLevel` and a critter of `rebirthMinTier` or better) and `Economy.rebirthMultiplier(rebirths + 1)`. The client shows the Rebirth button only while `canRebirth` is true; a carried critter can still refuse the request, so handle the reason. The multiplier now is `1 + rebirths * Config.Income.rebirthMultiplierStep`.
- `Net.DenState.eggPrice` (F04 fix, additive): what the next Buy Egg costs this player now, `Economy.eggCost(profile, onboardingStatus)`; 0 is the free rescue egg. The client shows it and never computes a price. The same number is the Player attribute `EggPrice` (display only), refreshed on every den push and on every `OnboardingChanged`.
- `Net.DenState.vaultSlots` (P2.8c, additive): the Vault slots the player can fill now,
  `Economy.vaultCapacity(profile, extra)`: saved `vaultSlots` (1 + rebirths) plus 1 while the vault
  slot pass's perk is active (owned, purchases on, policy known unrestricted). Critters already in
  the Vault stay when it drops, so the Vault can hold more than this. `Economy.denState(profile,
  extraVaultSlots?)`; IncomeService passes the pass's slot in every push and in `GetDenState`, and
  PurchaseService re-pushes after the policy answer or a pass purchase turns a perk on.
- **The Glow-factor helper (P2.8).** Server code accrues and collects only through
  `IncomeService.accrue(profile, now)` and `IncomeService.collect(profile, now)`, and a player's
  factor changes only through `IncomeService.setGlowInputs(userId, change, now)`, which accrues
  at the old factor first (see Purchases below). A profile that is not the one loaded in this
  server for its player accrues at factor 1 (offline income is unboosted). A source guard
  (`PurchaseSource.spec`) fails if `Economy.accrue`, `Economy.collect` or their boosted forms
  appear in `src/Server` outside the helper's markers.
- **P2.8 gate.** Every online accrue goes through the helper: no factor-1 accrue of an online
  player remains, and the guard's `PENDING` is empty. Landed in P2.8b (data, #132): the escrow
  store's `loadProfile` accrues through `IncomeService.accrue` (every profile it loads is loaded in
  that server, so online), and `DataService.seedTestSession` (Studio only) accrues through the same
  helper, handed to DataService by `EscrowService.start` (`DataService.setGlowAccrue`; DataService
  cannot require IncomeService), refusing before any change when none is registered. Landed in
  P2.8m (matchmaking, #133): `SnapshotService` accrues through `IncomeService.accrue` before
  `Matchmaking.buildSnapshot`, whose own accrue is then a no-op. The guard (`PurchaseSource.spec`)
  still fails if a new `Economy.accrue`, `Economy.collect` or `Economy.changeGlowInputs` call
  appears in `src/Server` outside the helper's markers, or if a snapshot is built without the
  helper's accrue first, and it keeps `Config.Flags.purchases` off while any such site exists.
  `Escrow.debitAbsentProfile` accrues an absent (offline) defender at factor 1, which is correct
  while VIP is online-only (D-061 (2)); reversing `vipBoostsOffline` must revisit it.

## Escrow

```
Pending ──debitDefender + markDebited──▶ Debited ──creditRaider + markCommitted──▶ Committed
   └──void (before any debit)──▶ Voided
```

Each arrow is two single-key writes; every step is idempotent by `raidId`
(`appliedTransfers` on each profile). Invariants, enforced by
`tests/specs/EscrowSimulation.spec.luau`:

1. A critter uid exists in exactly one place: one profile, or in flight for one raid.
2. Glow is conserved. A Live debit takes up to `glowRequested` from `stored`. An Async debit
   (P1.1) takes the raid's share (`RaidRules.lootGlow`'s share, revenge bonus included) of
   `stored` as it is at the debit, which the server accrues to the debit first (Money model: a
   defender loaded in that server at their own factor, through `IncomeService.accrue` (P2.8b);
   for a defender no server holds, at factor 1 by `Escrow.debitAbsentProfile` inside the one
   atomic write):
   the record's `glowRequested` (the snapshot's figure) is only the estimate the raid showed.
   Neither ever takes more than is stored, and the raider is credited exactly what was debited.
3. Repeating any step changes nothing after the first success.
4. Daily loss limits hold at the debit, by the record's `kind` (decision D-031):
   - Live: a live debit takes a critter that is still on its pad exactly when the den is not
     protected at that debit (`RaidRules.liveProtectedAtDebit`, read with the critter still in
     the den; the line is in Live loss rules). The debit that crosses the line lands, so the
     losses before any live steal were always under the line measured at that steal.
   - Async: no async debit takes a critter once the defender has lost
     `Config.Limits.maxLossesPerDay` critters that UTC day (live losses count toward it too).
5. An empty live commit grants nothing (decision D-033). A Live debit that takes no critter
   (the den is protected, or the critter is gone) and no Glow still writes its
   `appliedTransfers` entry, so it stays idempotent. It skips `RaidRules.recordIncoming`
   entirely: no shield, no revenge token, no `pairRaidsToday` increment (the raider's pair slot
   is not used up) and no "escaped" incoming raid-log entry. A Live debit that takes only Glow,
   and every Async debit that is not on a shielded den, empty or not, still records all four.
   An Async, non-revenge debit landing while `now < defender.shieldUntil` (review 08: another
   server's escape may have shielded the den since the raid started) takes no critter and no
   Glow, skips `recordIncoming` (the shield is not extended; no token, pair count or log entry)
   and still writes its `appliedTransfers` entry, so it is idempotent. A revenge Async debit
   ignores the shield, as at the start. The raider's credit is then empty (D-033 pattern: no
   critter, no Glow, nothing recorded) and the escape shows as nothing moved.
6. The raider's side of an Async credit (P1.3d). `Escrow.creditRaider` on an Async record that
   moved something (a critter or Glow) also records, in the same write as its `appliedTransfers`
   entry and from the record and the credit only:
   - the raider's Outgoing raid-log entry and one `pairRaidsToday` count against the defender
     (`RaidRules.recordOutgoing`, with `escaped = true`, the species and Glow credited, and
     `isRevenge`), so `canRaid`'s pair limit counts async raids;
   - for a revenge record with a `revengeRaidId`, that token removed from the raider's
     `revengeTokens`, if it is still there and targets this defender: one revenge raid per token
     (D-054). Matchmaking's revenge targets, `StartRaid` (`RevengeExpired`) and live revenge
     (P1.9, `NoToken`) then simply stop offering it.

   An empty Async credit (nothing moved) records none of them (the D-033 pattern; a raid that
   took nothing never counts toward the pair limit, D-053), so a failed or empty revenge raid
   keeps its token. A Live credit records none of them
   either: live raids are unchanged (live token spend is backlog, D-052). A repeat, a late or
   recovered credit, or a retry changes nothing, since a credit runs once per raidId.

`EscrowRecord.kind` (`"Live"` or `"Async"`) is set when the record is created and never changes
(`Escrow.canReplace`). Missing means `"Live"`: every record written before the field existed
is a Phase 0 live steal, so it needed no migration. `EscrowService.transferLive` creates
`"Live"` records; `EscrowService.transferAsync` (P1.1, an async raid's escape) creates `"Async"`
records, and its `glowRequested` is the snapshot's `RaidRules.lootGlow` estimate.

`EscrowRecord.liveBaseRate: number?` (decision D-034) is the defender den's Glow/s
(`Economy.denRate`) when the raider's grab was accepted, before the owner could be alerted.
It is the base for the defender's first live loss of the day, and at its own debit it is a
floor of the protection line (D-037; Live loss rules, below).

- **Set once.** `Escrow.create` takes it as an optional last argument, for Live records only.
  It must be nil or a finite number >= 0: NaN, inf, negatives and non-numbers fail
  `Escrow.checkLiveBaseRate`, which `Escrow.create` asserts. `EscrowService.transferLive`
  checks it first and returns `Refused` before any write, so a bad value never crashes a
  transfer half-way.
- **Rounded at create.** The stored value is rounded to the nearest 0.001 Glow/s. A short
  decimal survives the DataStore's JSON round trip exactly, so a retry's fresh record still
  equals the stored one, even if a future tuning value makes den rates long decimals.
- **Never changes.** It is part of the transfer's identity: `Escrow.sameTransfer` compares it
  exactly, and a missing value matches only a missing one. So `Escrow.canReplace` never lets a
  write fill it in, change it or drop it, and a retry with another value is refused.
- **Missing means no grab-time measurement:** records written before the field existed, and
  Async records. The debit then measures the den itself, as it did before D-034. No migration.

`EscrowRecord.revengeRaidId: string?` (P1.3d, additive) names the raider's revenge token that an
Async revenge raid uses: its key in the raider's `revengeTokens`, which is the raidId of the raid
on them that granted it. A credit that moved something removes that token (invariant 6, D-054).

- **Set once.** `EscrowService.transferAsync` takes it as an optional 7th argument, from the
  raid's server state (the token StartRaid accepted), and `Escrow.create` as an optional 10th.
  It must be nil, or a string of 1 to `Config.Escrow.maxRaidIdLength` characters on an Async
  record with `isRevenge = true` (`Escrow.checkRevengeRaidId`, which `Escrow.create` asserts).
  `transferAsync` refuses anything else before any read or write.
- **Never changes.** `Escrow.sameTransfer` compares it, so a retry must pass the same one, and
  `Escrow.canReplace` never fills it in, changes it or drops it.
- **Missing means no token is spent:** records written before the field existed, non-revenge
  and Live records, and a revenge raid whose caller passes none. No migration.

Only the call that creates a Live record, and its same-server retries while the server awaits
them (kept `createNonce`), debits the defender (`Escrow.advance`). That call sets
`EscrowRecord.createNonce` (a GUID; optional, missing on older records, no migration) so that a
create which landed but whose response was lost is still recognised as its own on retry
(`Escrow.decideCreate`) and driven forward instead of voided. The nonce never changes once
written (`Escrow.canReplace`). Every later path is `Escrow.recover`, which never debits a Live
record afresh. It runs on either party's load, with the parties loaded in that server:

- Live `Pending`, defender loaded: their saved debit moves the record to `Debited`. No debit:
  first a confirmed save by the session that still holds the defender's lock, without an entry
  for the raid (`Store.saveProfileWithoutEntry`), then `Voided` (nothing moved). A server whose
  lock was taken by another server cannot produce that save, so it never voids.
- Async `Pending` (P1.1): never voided. Any path, from any server, as often as it runs, delivers
  the debit: with the defender loaded there, debit and save their profile; otherwise
  `Store.debitAbsent` (optional in `Escrow.Store`, required for Async records), which writes the
  debit to the defender's saved profile in one atomic write that lands only while no server
  holds it and returns the saved entry, or, when a server holds it, asks that server by message
  and returns nil (that server's recovery delivers it). Then `Debited` as above.
  `Escrow.debitDefender` is idempotent by raidId, so a debit delivered twice, late, or by two
  servers lands once, and its daily loss rule is judged where it lands.
- Live `Pending`, defender NOT loaded (left or server closed after the debit saved but before the
  record did): `Store.readAbsentDebit` (optional; `DataService.readSaved`: a plain `GetAsync`
  that ignores ProfileStore's `ActiveSession`, so a dead or live server's lock cannot strand it; no lock, no
  write, no retry; `"held"` only when the profile is loaded here or in Memory mode) reads the defender's saved
  entry for the raid. A saved entry proves the debit under any lock: only a lock holder's save writes it. An entry -> `Debited`, then
  credited if the raider is loaded. No entry, loaded here, or no save: left as is, never voided (an absent
  defender proves nothing). `needFor` routes such a record to the raider's server, which keeps retrying.
- `Debited`, raider loaded: credit, then `Committed`. A server that saves `Debited` while the raider
  is not loaded there sends the raider's profile an `EscrowCredit` wake-up.

Retrying `EscrowService.transferLive` (P0.5): call again with IDENTICAL arguments (raidId,
raider, defender, critterUid, glowRequested, isRevenge, liveBaseRate). Once a record is stored,
the same raidId with any other argument returns `Refused` ("raidId already used by a different
transfer"). While
the server still waits on a retry of the raid (an earlier call returned `InFlight`), the retry
reuses that call's `createNonce`. So a create that landed but lost its response is still the
call's own, and the steal continues (`Escrow.advance`) instead of being voided.

Decision D-012's race (a debit by message, or to an offline profile, landing after a void) is
closed by the Async rule above: no Async record is ever voided, so a late debit has no void to
race. Live records keep the void, and only their creating call debits them. Cancelling an async
raid after its record exists would need a void that a later debit must refuse (a tombstone
written inside the void proof save); nothing does that today.

`appliedTransfers` entries are pruned after `Config.Escrow.appliedTransferRetentionSeconds`, but
only by EscrowService after reading the player's `Open_` index, and never for a raidId still
listed there. `Profile.prepare` does not prune them.

If you change `Escrow.luau`, `RaidRules.recordIncoming`, `RaidRules.recordOutgoing`,
`RaidRules.recordLiveLoss`, `RaidRules.liveProtected`, `RaidRules.liveProtectedAtDebit` or
anything in `appliedTransfers`, the simulation must still pass, and the `reviewer` agent must sign
off.

## Matchmaking

Snapshots (SnapshotService) are saved on leave and every `Config.Snapshot.intervalSeconds` while
online, built from a copy of the profile (the live profile is not accrued). Optional
`DenSnapshot.blockedUserIds` is the owner's last reported Roblox block list; missing blocks
nobody, so no migration. Until a session's first report, the previous snapshot's list is kept.

MemoryStore (MatchmakingService). In `Memory` persistence (D-019) all of it lives in server
memory instead, so test ids never reach a real pool.

| Structure | Key | Value | TTL |
| --- | --- | --- | --- |
| Sorted map `Pool_<band>` per `Matchmaking.powerBand` | userId | `Matchmaking.encodeEntry` array; sortKey `lastActiveAt` | `Config.Matchmaking.activeWithinSeconds` |
| Hash map `RaidLocks` | defender userId | `{ raiderUserId, raidId, released?, shieldUntil? }` | `Config.Raid.lockTtlSeconds` (360 s: duration + stream-in + escrow worst case; the escape refreshes it). Released: the shield's remaining time (at least 10 s) when the lock carries one, else 10 s |
| Hash map `Presence` | userId | `{ jobId, placeId, at }` | 2.5 x `Config.Matchmaking.presenceRefreshSeconds` |

- Only offline dens are listed: an entry is written when a leave snapshot saves and removed
  when the player's profile loads again.
- One raider per defender: `MatchmakingService.acquireLock` / `releaseLock` are single
  `UpdateAsync` calls (`Matchmaking.lockCheck` / `lockAfterRelease`). A retry with the same
  raidId keeps the lock; an unreadable lock counts as held. Acquire refuses while
  `Config.Flags.raids` is off and fails closed during a MemoryStore backoff; release is never gated.
- The async-escape shield is kept in the lock value: `releaseLock(defender, raidId, shieldUntil?)`
  stores `shieldUntil` (never lowered) with a TTL of its remaining time, so `acquireLock(...,
  isRevenge)` on any server refuses `"Shielded"` until it ends, unless the raid is a revenge (whose
  lock carries the shield on). `refreshLock` gives a holder's own lock a fresh TTL when its escape
  starts. `acquireLock` returns the shield the lock carries as a third value; `AsyncRaid` keeps it and
  releases every end (escape, timeout, tag, retreat, left, failed entry, shutdown) with
  `max(carried, outcome.shieldUntil)`, so a revenge raid that does not escape leaves the shield in
  `RaidLocks` for its remaining time. The lock/pool shield may run past the profile's one for an
  escape that moved nothing (an empty debit on a shielded den still reports now + the shield).
  `Escrow.debitDefender` is the backstop for a record that lands anyway.
- `MatchmakingService.getPresence(userId) -> (Presence?, ok)`: `ok = false` means the read failed
  or was skipped (backoff, storage undecided), so nil is "unknown", not "offline". `ok = true` with
  nil is a real "no row". StartRaid fails closed on `ok ~= true`.
- `Net.Requests.GetRaidTargets` returns `{}` unless `Config.Flags.raids` and `asyncRaids` are
  on. Rows: revenge targets first (`Matchmaking.revengeTargets`: any power band, at most
  `Config.Matchmaking.maxRevengeTargets`, pair limit counts), then `pickCandidates`.
  `RaidTarget.revengeRaidId` is set on revenge rows (pass it to StartRaid); `topTier` is the
  highest tier on the den's pads. No row ever shows exact Glow.
- Blocked players never match, either direction: the raider's reported list, and each target's
  snapshot `blockedUserIds`. A target whose snapshot cannot be read is not shown. Exception: a
  revenge ignores the target's list (the original raider cannot block their way out of revenge);
  the revenger's own list still refuses it. This holds on the portal row, `StartRaid` and live.
  The raider's own list is the session report, else the raider's last snapshot list
  (`Matchmaking.ownBlockList`). Unreadable fails closed: the portal shows no rows; `StartRaid`
  answers `Unavailable`.
- Reporting (F19): no remote and no stored report. The Raid Log's Report card hands off to Roblox's
  own report flow and collects nothing. Its Block button calls `SetCore("PromptBlockPlayer")` only
  for a player in this server; the new list reaches the server through `ReportBlocked`. Blocks made
  on a Roblox profile outside the game apply from the next join (the list is read on join). Log
  rows are never hidden, and there is no game-side hide list.
- `Net.Requests.ReportBlocked` (RemoteEvent, `{ number }`): distinct positive whole userIds, at
  most `Config.Matchmaking.maxBlockedUserIds`; anything else is ignored.
- Limits per 10 s: `Net.Limits.GetRaidTargets` 3 (and one call at a time per player),
  `Net.Limits.ReportBlocked` 2, `Net.Limits.JoinRevengeServer` 2.

Live revenge (P1.9): join the server of the raider who robbed you while they are online.

- `RaidTarget.raiderOnline: boolean?` is set on revenge rows: true when the raider is in this
  server or has a fresh `Presence` row for another server of this place (cached 15 s). A hint
  for showing the button; missing or false means offline or unknown.
- `Net.Requests.JoinRevengeServer` (RemoteFunction, `(revengeRaidId) -> Net.RevengeJoinStatus`),
  one call at a time and one teleport in flight per player. The server checks, from its own
  state only: `Escrow.canStartTransfer(Config.Flags, "Live", true)` (so `raids` and
  `asyncRaids`), then `Matchmaking.liveRevengeToken` on the caller's own profile (token held,
  unexpired, not self, the live pair limit `min(maxRaidsPerPairPerDay, maxStealsPerPairPerDay)`
  not reached), and the REVENGER's own block list not naming the target (session report, else
  snapshot list; unreadable refuses as `Busy`). The target's list is ignored: the original raider
  cannot cancel a revenge by blocking the victim. Raider in this server: the caller lands at once. Otherwise
  `Matchmaking.presenceRoute` must say `Teleport` and the server calls `TeleportAsync` with
  `TeleportOptions.ServerInstanceId` = the presence `jobId`.
- `Net.RevengeJoinStatus` `{ state, revengeRaidId, targetUserId?, reason? }`: `Teleporting`,
  `Arrived` or `Failed`. Reasons: `SwitchedOff`, `Invalid`, `NoToken`, `Expired`,
  `Unavailable` (the revenger blocked the target), `PairLimit`, `Busy`, `RaiderOffline`,
  `ServerFull`, `ServerGone`, `TeleportFailed`. On the last five the UI offers the async revenge
  raid (`StartRaid(targetUserId, revengeRaidId)`) instead.
- `Net.Pushes.RevengeJoinStatus` (same payload): a `Failed` after `Teleporting`
  (TeleportInitFailed), and the landing server's `Arrived` or `Failed`.
- Teleport data is `{ liveRevengeRaidId }` and only a hint (`Matchmaking.readRevengeHint`):
  clients can forge it. After the arriving player's profile loads, the landing server repeats
  every check on that profile and needs the raider in THIS server with a loaded profile and a
  den. Then the character lands on the street in front of the raider's den
  (`Matchmaking.revengeLanding`, outside every den) and the revenge is active in server memory.
- A token is never spent by any of this, including a failed teleport. It is spent only when a
  revenge raid starts. `MatchmakingService.getLiveRevenge(player)` re-checks everything (no
  yield) on every call. Lockdown still blocks entry (D-013) and the live loss rules apply
  unchanged.

## Kill switches

`Config.Flags` holds one boolean per feature: the committed ceiling. `false` turns the feature off
everywhere. Only `FlagService` (server) reads `Config.Flags`; every other service asks
`FlagService.get(name)` (or `StudioFlags.get`) and checks it before acting on a request. Raid and
transfer starts go through the pure `Escrow.canStartTransfer(FlagService.killSwitches(), kind,
isRevenge)`. EscrowService and RaidService must call it before starting any raid or transfer.

Live flags (F22): `effective[name] = Config.Flags[name] and live[name] ~= false`
(`FlagRules.resolve`). The live source is Experience Configs (ConfigService), boolean keys
`Config.LiveFlags.keyPrefix .. name` (`flag_raids`, ...). A live value can only switch a flag off
(only an exact boolean `false` counts); it never raises a flag above `Config.Flags`, so
`purchases`, `notifications`, `asyncRaids` and (until the week-two publish) `events` stay off whatever the dashboard says. Unknown names
and non-boolean values are ignored with a warning. Before the first good read the committed values
apply; after a failed read the last good values stay. No remote reads or changes a flag. A change
reaches running servers within about `pollSeconds` (30 s) or sooner via `UpdateAvailable`.
Studio never calls ConfigService unless `ServerStorage.StudioUseLiveConfig` is true. Studio-only
flip: ServerStorage attribute `StudioFlagOff_<name> = true` forces that flag off on the running
server (ignored in a live server).

`Config.LiveFlags` keys: `pollSeconds` 30, `firstLoadWaitSeconds` 5, `retryBaseSeconds` 5,
`retryMaxSeconds` 60, `keyPrefix` "flag_".

| Flag | Gates | Default |
| --- | --- | --- |
| `raids` | Master switch: starting any raid or escrow transfer of any kind (live, async, revenge) | `true` |
| `asyncRaids` | Additionally gates async raids and revenge raids (new `Async` transfers, and any transfer with `isRevenge`); needs `raids` on too | `false` |
| `purchases` | Robux products and passes (PurchaseService: offers, perks, receipts), and Robux-linked Glow multipliers (`Economy.glowBoostFactor`'s `purchasesEnabled`, D-032) | `false` |
| `trading` | Trading (post-launch) | `false` |
| `notifications` | Experience notifications (NotificationService) | `false` |
| `events` | Night events (F23, EventService): the clock, Lighting, wisps, raid shards and the event shop. Read only through `StudioFlags.eventsOn()` (`FlagService.get("events")`, or in Studio `ServerStorage.StudioEvents == true`; a `StudioFlagOff_events` wins). Turning it on is one Config line in the owner's week-two publish, with the event dates | `false` |

Unknown transfer kinds are always refused. Switches block STARTING new raids and transfers only.
Escrow recovery and transfers already in flight are never gated: records in `Pending` or
`Debited` always advance to completion, so turning a flag off cannot strand loot in flight.
Raid semantics approved by Kian 2026-10-28 (decision D-002).

Defaults turn on only the features that exist. Adding a flag is a contract change.

Rollout (D-049): `asyncRaids` is flipped only after every server running pre-P1.1 code is shut
down, since such a server would recover an Async record under the Live rules and could void it.

## Night events (F23, EventService)

Data-driven: an event is a row of `Config.Events.list`; a later event is a new row only. Pure rules
in `src/Shared/Events.luau` (`now` and rolls are arguments), server in `Services/EventService`.
Off unless `Config.Flags.events` (live, off-only through FlagService) is on **and** a row's window
is open. Switching the flag off mid-event ends it on the next tick (wisps removed, Lighting
restored, `EventChanged{active=false}`); shards and bought critters are kept.

### `Config.Events`

`tickSeconds` (1), `pickupCheckSeconds` (0.2), `maxWindowSeconds` (7 days; a longer window is bad
data and counts as off), `dailyShardCap` (600 per UTC day) and `list`. A row:
`id` (permanent save key `^[a-z0-9_]+$`, at most 32 characters, never reused), `name`,
`startsAt` / `endsAt` (unix seconds UTC; 0 and 0 = not scheduled = off), `lighting`, `music`,
`wisps`, `raidShards`, `shop`.

- `lighting`: allowlisted keys only (`Events.LIGHTING_KEYS`: ClockTime, Brightness,
  ExposureCompensation, Ambient, OutdoorAmbient, ColorShift_Top, ColorShift_Bottom, FogColor,
  FogStart, FogEnd), plus `atmosphere` (`Events.ATMOSPHERE_KEYS`: Density, Offset, Color, Decay,
  Glare, Haze) and `sky` (`Events.SKY_KEYS`: MoonAngularSize, StarCount). Colours are `"#RRGGBB"`.
  The server snapshots the current values at start and restores them exactly at the end; no tween.
  `atmosphere` goes on an existing `Atmosphere` or a created `EventAtmosphere` (destroyed at the
  end); `sky` only on an existing `Sky` (otherwise one warning).
- `music = { id, volume }`: id 0 = none (Haunted Moon ships 1840868658); a non-zero id must be an approved row in
  `assets/LEDGER.md` (`Config.spec`). The client plays it, so it obeys the music setting.
- `wisps = { spawnTag, spawnEverySeconds, maxAlive, lifetimeSeconds, pickupRange, odds }`; `odds`
  rows `{ kind, weight, shards }`, weights sum to 1. Wisps spawn on parts tagged `spawnTag`;
  DenWorldService builds six invisible markers (`Plots.wispSpots()`, ring radius 15 on the plaza,
  `Plots.Layout.wisp*`) under `workspace.World.WispSpawns` and tags them with each row's tag.
- `raidShards = { escape, revengeEscape }`: shards for a successful escape (live or credited
  async; a `pending` async escape earns none), granted once per raidId. That guarantee comes from the callers: `DataService.countSuccessfulRaid`'s memory is per server, but each live carry escape has a fresh GUID raidId and an async run reports its escape once.
- `shop` rows: `{ id, kind = "egg" | "critter", price, speciesId?, limitPerEvent?, mutationOdds? }`.
  Egg: a normal egg (`Economy.rollTierUpTo(Config.Economy.eggMaxTier)`, never an event-only species)
  plus a mutation roll over `mutationOdds`. Critter: a fixed purchase of an `eventOnly` species.
  `limitPerEvent` counts purchases (`eventBuys`), never ownership.

`Events.validateConfig(Config.Events)` returns the problems (ids, windows, allowlists, colours,
odds summing to 1, whole-number prices, mutation names, eventOnly species); `Config.spec` asserts it
is empty and `EventService.start` refuses to run on a bad config.

`Data/Critters` `midnight_mew` (Secret, eventOnly) earns 4,000 Glow/s, and `CritterCatalog.TIER_GLOW_RANGE.Secret` is `{ 3001, inf }` (just above Mythic's 3,000) so the catalog validator accepts it.

### Saved fields and DataService

`moonShards`, `eventBuys`, `eventShardsToday` (Phase 2 profile fields table): optional, no
migration; a corrupt stored value reads as the default; `Profile.new` sets none. Only DataService
writes them, through two non-yielding APIs that wrap the pure functions on the profile loaded in
this server and never force a save:
`DataService.grantEventShards(userId, amount, now, cap) -> number` (the amount granted: whole
numbers >= 1 only, never past `cap` per UTC day of `now`) and
`DataService.buyEventItem(userId, event, itemId, now, rolls) -> (Critter?, reason?)` (one
synchronous check-and-write: debit, `eventBuys += 1`, new critter in Inventory; a refusal writes
nothing; reasons `NoEvent`, `UnknownItem`, `Limit`, `NotEnoughShards`, `UidTaken`, `BadRolls`,
`NoSpecies`, `NotLoaded`). Shards are earn-only: PurchaseService never touches them.

### Remotes (Net)

| Remote | Kind | Args | Limit / 10 s | Answer |
| --- | --- | --- | --- | --- |
| `GetEventState` | Request | `()` | 5 | `EventState?`; nil = profile not loaded or rate limited |
| `BuyEventItem` | Request | `(itemId)` | 5 | `EventBuyResult` |
| `EventChanged` | Push | `(EventState)` | n/a | to everyone when an event starts or ends; to one player on join, a wisp or raid grant (`gained`, `capped`) or a buy |

`itemId` must be a string of at most 32 characters matching `^[%w_]+$` and in the active event's
shop; anything else, or a rate limit, answers `UnknownItem` with no work done. Other reasons:
`SwitchedOff` (flag off), `NoEvent`, `NotEnoughShards`, `Limit`, `NotLoaded`. The client sends only
the id, never a price, amount, roll or position. There is no wisp or pickup remote: pickup is
server-side (nearest eligible player within `pickupRange`, alive, profile loaded, no recent
`RaidService.recentJump`, under the daily cap; the wisp is destroyed before shards are granted).
Shapes (mirrors of `Net.luau`):

- `EventShopRow`: `{ id: string, kind: "egg" | "critter", price: number (Moon Shards), speciesId: string?
  (critter rows), limit: number? (nil = no limit), bought: number (this player, this event),
  tierOdds: { { tier, chance } }? and mutationOdds: { { mutation, chance } }? (egg rows only, exactly what
  the server rolls, each summing to 1) }`.
- `EventState` (GetEventState answer and the EventChanged push): `{ active: boolean, shards: number
  (always set; leftovers carry over), eventId: string?, name: string?, endsAt: number? (unix seconds UTC),
  shardsToday: number?, dailyCap: number?, wispOdds: { { kind, chance, shards } }?, shop: { EventShopRow }?
  (all of these only while active), gained: number?, capped: boolean? (only on the push that follows a
  grant; capped = the daily cap stopped part of it) }`.
- `EventBuyResult`: `{ ok: boolean, reason: string? (when not ok, one of the reasons above), critter:
  Critter? (the new critter; it may already be placed), shards: number (the balance after) }`.

An event never starts while an earlier Lighting restore is still pending: `startEvent` retries the
restore first and waits for the next tick if it fails, so the original Lighting is never overwritten.

### Raid hook and RaidService

`RaidEvents.succeeded(userId, raidId, isRevenge?)` gained its third argument (live passes the
escape's own revenge flag, async passes `run.isRevenge`). Inside its counted-once branch (a number
from `DataService.countSuccessfulRaid`) it calls `EventService.onEscape(userId, raidId,
isRevenge)` (found by name, under pcall, like NotificationService) after escrow credited the loot.
`RaidService.recentJump(player) -> boolean` is a new export over the existing MoveWatch: it samples the player's position first (like the grab path), then reads the jump block. EventService treats a pcall failure as a refusal.

### Analytics

Currency `MoonShards`, three economy flows: `WispShards` (Source, Gameplay, sku `Wisp`),
`RaidShards` (Source, Gameplay, sku `RaidEscape`), `EventShop` (Sink, Shop, sku `EventShop`). Custom
events (listed in `design/ANALYTICS.md`): `event_started_seen { hoursSinceStart }` (once per player
per session while active), `event_wisp_collected { shards, capped }`,
`event_item_bought { kind, price, mutation }`. The item id is never in a flow.

### Studio-only overrides

Read only behind `RunService:IsStudio()`, set through MCP during play, never saved into the place
(ServerStorage attributes): `StudioEvents = true` (counts the `events` flag as on;
`StudioFlagOff_events` still wins), `StudioEventOpen = "<eventId>"` (opens that row from the moment
it is set for `StudioEventSeconds`, default 3600, via `Events.withWindow`; clearing it closes the
window on the next tick), `StudioEventNow = <unix s>` (replaces `now` for every event decision).
`ServerStorage.EventTestHook` (BindableFunction, Studio only): `("grant", userId, n)` through
`grantEventShards` (so the cap applies), `("state", userId)` returns the state as JSON.

## Schema changes

1. Add the field with a default in `Profile.new`.
2. Add `migrations[n]` in `Profile.luau` and bump `Config.SCHEMA_VERSION`.
3. Add a test that migrates an old-shape profile.
4. Never remove or rename a persisted field without a migration.

An optional field whose absence means the old behavior needs neither a migration nor a
`SCHEMA_VERSION` bump, but it does need an old-save test (e.g. `untradeable`, D-005).

## Live raids

Live stealing happens in an online owner's den (RaidService, decision D-003).

- Carrying or dropping a critter never changes any profile; only an escape committed through
  Escrow (`EscrowService.transferLive`) moves ownership. A dropped critter goes back to its pad.
- Phase 0 live steals take the critter only, no stored Glow (D-015).
- `Net.Limits.GrabCritter` (5 per 10 s) also limits live grab starts from the steal prompt.
- `Net.Pushes.BeingRaidedLive` (raiderUserId) goes to the den owner when a raider grabs.
- `Net.Pushes.RaidEnded` goes to the raider whenever a live carry ends (decision D-020). In the
  `RaidEnd` payload, `escaped` is true only when `transferLive` returned `Committed`. `raidId` is
  the escrow raidId, or `""` for a drop before escape. `speciesId` is set, and `glow` is 0.
- Live revenge steal (P1.9b): a grab in the den of the player's active live revenge target
  (`MatchmakingService.getLiveRevenge`, never client data; `RaidRules.liveRevengeAgainst`) is a
  revenge: the grab's kill switch is `Escrow.canStartTransfer(Config.Flags, "Live", true)`, and
  nothing else changes (Lockdown, live loss rules, Glow 0). At the escape the revenge is read
  again (`RaidRules.liveRevengeAtEscape`); `transferLive` gets `isRevenge = true` only if the same
  revenge is still active, else the carry escapes as a plain live steal. RaidService never
  touches a revenge token.

Tuning lives in `Config.LiveRaid`:

| Key | Launch value | Meaning |
| --- | --- | --- |
| `lockdownSeconds` | 45 | How long a Lockdown lasts |
| `lockdownCooldownSeconds` | 120 | Wait after a Lockdown ENDS before the owner can start another |
| `tagRange` | 6 | Studs: how close the owner must be to tag a raider |
| `grabHoldSeconds` | 1 | How long a raider holds the grab to pick a critter up |
| `grabRange` | 10 | Studs from the raider's root part to the pad centre: how close a raider must be to start a grab and to keep holding it (D-018) |
| `approachMaxSpeed` | 32 | Studs/s of X/Z movement the grab approach check allows (MoveWatch refill rate) |
| `approachLagSeconds` | 1 | Seconds of that speed a lag freeze may bank |
| `approachSlackStuds` | 6 | Extra studs of allowance on top of the lag bank |
| `spawnGraceSeconds` | 2 | After a new character appears (respawn) the watch is anchored at the server's spawn placement and grabs are refused this long (client moves in it are charged) |
| `approachBlockSeconds` | 3 | After a jump (movement over the budget) grabs are refused with `TooFast` this long |
| `postLossSafetySeconds` | 60 | After a live loss, nobody can grab from that den this long (D-031) |
| `maxStealsPerPairPerDay` | 2 | Live steals between the same two players per UTC day (D-031) |
| `protectionLossShare` | 0.5 | Share of the den's Glow/s that, while today's live losses reach it, protects the den from live steals (Live loss rules, rule 3) |

The last three are Kian's launch values, tuned in Phase 3 from live data (P3.9).

`Net.Requests.Lockdown` is `() -> boolean` (true if a Lockdown started), limited by
`Net.Limits.Lockdown` (3 per 10 s). Lockdown rules:

- Only the den's owner can start one, and it applies to live raids only.
- It blocks ENTRY only. Raiders already inside can leave, but a carried critter drops at the
  border.
- Lockdown blocks every live raider, revenge included (D-013). The one exception is a finished
  lockpick (Gear, below): it lets that raider in for that one Lockdown, and never lets a critter
  out (it still drops at the border).
- The cooldown counts from the END of a Lockdown (decision D-011). For a Lockdown started at
  server time `start`: `LockdownUntil = start + lockdownSeconds` (when it ends) and
  `LockdownReadyAt = LockdownUntil + lockdownCooldownSeconds` (the earliest the owner can start
  the next one). A den is locked at most 45 s in every 165 s.
- Duration and cooldown are enforced server-side from the server's own state. The client only
  asks; `LockdownUntil` and `LockdownReadyAt` below are for display.

## Async raids

Raids on an offline den, rebuilt from its snapshot in a pocket den far off-map in the raider's
own server (RaidService + `Raid/AsyncRaid.luau`; rules in `RaidRules`, "Async raids").

- `Net.Requests.StartRaid` `(targetUserId, revengeRaidId?) -> RaidStart | RaidRefusal?`. A refused
  well-formed call answers `Net.RaidRefusal` `{ reason }`, where `reason` is `RaidRules.publicRefusal`:
  `Shielded` (also new-player protection and the loss cap), `OutOfBand`, `Locked`, `PairLimit`,
  `SwitchedOff`, `RevengeExpired`, `Busy` (a revenge token whose earlier escape is still settling), else `Unavailable` (a block, no snapshot, owner online, presence
  unknown: never named). nil = malformed call or rate limited,
  `Net.Limits.StartRaid` per 10 s and one call at a time. The server re-checks everything the
  target list did, from the snapshot: `Escrow.canStartTransfer(Config.Flags, "Async", isRevenge)`,
  the den's power inside the raider's `Matchmaking.bandsToRead` (`Matchmaking.inBand`,
  `OutOfBand`; a revenge is exempt), `RaidRules.canRaid`, then the defender's raid lock read-only
  (`MatchmakingService.peekLock`: `Locked`, or `Shielded` from the lock's kept shield), then at least
  one Pad critter (`NothingOnPad`), and only then the private facts, so a public reason never implies them (a lock
  refusal that only shows at the atomic acquire answers `Unavailable`): blocks both ways (a revenge ignores the
  target's list) and the owner not online (a player here, or presence younger than
  `RaidRules.Pocket.presenceFreshSeconds`: raided live instead). A revenge id must be a token in the raider's own profile against that target. It is also refused as `Busy` (`RaidRules.Reason.RevengeBusy`; the token is still live, so never `RevengeExpired`) while an earlier revenge escape on the same token is unsettled: this server's revenge raid running or its escape settling (marked from the moment the revenge raid starts), or an `Open_<raiderUserId>` escrow entry whose record names the token (or a record-less entry younger than 15 minutes), on any server (`Escrow.revengeTokenOpen`). The token itself is spent only by the credit (D-054); `shieldBypassUsed` is never written.
  Then it takes the defender's raid lock, released on every end.
- `RaidStart`: `raidId`, `targetUserId`, `endsAt` (server time, `workspace:GetServerTimeNow()`,
  start + `Config.Raid.durationSeconds`), `gatePosition` (Vector3), `critters`
  (`{ PocketCritter }`: uid, speciesId, mutation, padIndex, position; Pad critters only),
  `isRevenge`. Nothing in it carries Glow or the owner's block list.
- `Net.Requests.GrabCritter` (RemoteEvent `(raidId, critterUid)`, `Net.Limits.GrabCritter`), or the
  pocket pad's prompt. The server checks the timer, one carry at a time, that the uid is a Pad
  critter of the raid's own snapshot copy that the pocket laid out, and range from the server
  root part to the server pad (`Config.LiveRaid.grabRange`). Vault critters are never in a
  snapshot, so never stealable.
- Carry speed is `RaidRules.carryWalkSpeed`, times any trap slow. Too fast (movement budget) or
  too high while carrying, or a Trapdoor, puts the critter back on its pad; the raid goes on.
- `Net.Pushes.RaidEnded` ends every async raid, with `reason`: `"Escaped"` (gate while carrying;
  `escaped` is true only once the loot has moved), `"Timeout"`, `"Tagged"` (a guard),
  `"Retreat"` (gate with nothing), `"Left"`, `"Error"`. The raider is sent back to their den.
  For `"Escaped"` the push comes once escrow answers (`RaidRules.asyncEscapeOutcome`, P1.3b):
  - `escaped = true`: the loot is in the raider's profile. `speciesId` and `glow` are what was
    credited (the raider's `appliedTransfers` entry), never the snapshot's figure. `speciesId` is
    nil when only Glow moved (the critter had left its pad, or the den hit its daily loss cap).
  - `pending = true` (additive, optional): escrow is still delivering, usually because the owner
    is online in another server. It lands on its own and never voids; `speciesId` and `glow` are
    the carried critter and the estimate. Show "on its way"; DenChanged shows the truth.
  - `escaped = false` and no `pending`: nothing moved (Refused). `speciesId` is what was carried,
    `glow` is 0.
- `Net.Requests.GetRaidLog` `(markSeen: boolean?) -> { RaidLogEntry }?`: the player's own log,
  newest first. `nil` = not ready (profile not loaded yet, or rate limited): the client retries
  with backoff and never treats it as an empty log. Marks the log seen only when `markSeen == true`
  (the player is looking at it); a background or login fetch sends nothing and marks nothing.
- Raid code never writes a profile. An escape goes to `RaidService.onAsyncEscape`, which calls
  `EscrowService.transferAsync` (Async kind). The escrow debit writes the defender's shield,
  revenge token, pair count and Incoming log entry (`RaidRules.recordIncoming`). The escrow
  credit writes the raider's Outgoing log entry and pair count (`RaidRules.recordOutgoing`) and,
  on a revenge raid, removes the named revenge token (Escrow invariant 6, P1.3d, D-054), but
  only when something moved. A revenge escape passes the raid's `revengeRaidId` as
  `transferAsync`'s 7th argument.
- StartRaid fails closed when the owner's presence cannot be read (`PresenceUnknown`), and also
  honours, until the den's next snapshot, the shield of an escape this server just completed.
  Across servers the shield is the one in the `RaidLocks` value (Matchmaking), refused
  `Shielded` at the lock unless revenge; `Escrow.debitDefender` takes nothing from a shielded den
  even if a record lands anyway (Escrow invariant 5).

## Gear

Raider gear (P2.10, D-059): `src/Server/Raid/Gear.luau` applies it, the rules are pure in
`src/Shared/GearRules.luau`, tuning is `Config.Gear`. Levels are the profile's `gear` field
(`Profile.gearLevel`, 0 = not owned, C6). Raid code only reads them; buying and upgrading is
economy's (below).

- `Net.Requests.UseGear` `(gearId, target?) -> GearUseResult` (`ok`, `reason?`, `readyAt?`,
  `charges?`), `Net.Limits.UseGear` (6 per 10 s). `target` is a Vector3 aim point, used by the
  grapple only. The server checks, in order (`GearRules.canUse`): a known id, level >= 1, the raid
  kind (the lockpick is refused in a pocket: `LiveOnly`), no lockpick under way, the cooldown, the
  async raid's charges, free hands (grapple, lockpick), no trap slow on (grapple, coil). Then each
  effect's own checks; the cooldown and a charge are spent only when the effect happened.
  `readyAt` is server time (`workspace:GetServerTimeNow()`). `reason` is a `GearRules.Reason`.
- `Net.Requests.GetGear` `() -> { GearSlot }` (`id`, `level`, `readyAt` (0 = ready), `charges?`
  (in an async raid), `liveOnly`), in `Profile.GEAR_IDS` order. `Net.Limits.GetGear` 5 per 10 s.
- `Net.Pushes.GearUsed` `(GearEvent)`, effects only: `state` `"Used"`, `"Done"` /
  `"Interrupted"` (a lockpick), `"Ended"` (a decoy popped early); `gearId`, `userId`, `at`, and
  per item `endsAt`, `position`, `from`, `direction`, `radius`, `plot`, `reason`. To every player
  for the shared world, to the raider only for a pocket.
- `Net.Requests.UpgradeGear` `(gearId) -> (boolean, string?)`, served by IncomeService (P2.8c), Glow only,
  never Robux. `Net.Limits.UpgradeGear` 5 per 10 s; the den accrues through the helper first.
  On false the second value is a server-built reason (`Economy.gearRefusal`): `"Need N more Glow"`,
  `"Max level"` or `"Not available right now"` (unknown id, kill switch off, corrupt price); none for a
  rate limit, unloaded profile or bad argument. Analytics and the push after success are `pcall`'d.
  `Economy.buyGear(profile, gearId, now, shop)` buys level 1 or upgrades one level: it checks a
  finite `now`, a known id, the gear kill switches (`GearRules.switchedOn(Config.Gear, id)`, so
  `Config.Gear.enabled` false or the lockpick's own switch refuses), not at max level, a price that
  is a positive finite number (`GearRules.upgradeCost(gearId, level)`, level 0 = buying it), and
  banked Glow >= the price (stored Glow never counts; a NaN balance is never enough). Then it
  writes `Profile.setGearLevel(level + 1)` and spends, in one call that never yields. `shop` passes
  GearRules' and Profile's functions in, because Economy cannot require them (they require
  RaidRules, which requires Economy). On success the server fires `DenChanged`; the client asks
  `GetGear` for the new level. A purchase mid-raid changes that raid's async charges only from the
  next raid: charges fill once, at raid start (`AsyncRaid.enterPocket` calls `Gear.fillCharges`), and a
  level-0 item has 0 (`GearRules.asyncCharges(id, 0)` = 0).
- Cooldowns and async charges are server memory, per player, cleared on leaving. Gear works only
  while `raids` is on (RaidService's `Escrow.canStartTransfer(Config.Flags, "Live", false)`).
- Gear kill switches (D-068), inside `Config.Gear`, not `Config.Flags`, checked by
  `GearRules.canUse` (`GearRules.switchedOn`) right after the id. Missing reads as on; anything
  but `true` or missing is off. Off refuses new `UseGear` calls with `SwitchedOff` and changes
  nothing else (running effects finish, `GetGear` still answers, held lockpick passes stay).

  | Switch | Turns off | Default |
  | --- | --- | --- |
  | `Config.Gear.enabled` | Every gear item | `true` |
  | `Config.Gear.items.lockpick.enabled` | The lockpick only (it narrows D-013; Kian decides at the gate) | `false` (off at launch, DECISIONS 2026-11-30; a Studio playtest can switch it on: `GearTestHook` `switch lockpick on`) |

| Item | Live (shared world) | Async (pocket) |
| --- | --- | --- |
| `grapple` | Zip up to `range` studs (horizontal) to a point in server line of sight, with ground under it, at most `maxRise` higher. Never while carrying, never while trapped, never into a den whose Lockdown would push you out | Same, landing on the pocket floor only |
| `smoke` | A cloud (`radius`, `seconds`). A carrier inside any cloud is tagged at `tagRangeShare` x `Config.LiveRaid.tagRange` | Guards cannot see a raider inside their own cloud (they still tag one they walk into) |
| `decoy` | A dummy running ahead (`speed`, `seconds`), display only; popped by any other player within tagRange | A guard that sees it chases it instead of the raider; popped when a guard reaches it |
| `speedCoil` | Walk speed x (1 + `speedBonus`) for `seconds`. A carrier is never sped past the normal walk speed. The carry speed checks allow the coil until `coilGraceSeconds` after it ends | Same |
| `lockpick` | Stand outside a locked-down den, within `range` of its border, for `pickSeconds`; moving more than `moveTolerance`, the owner within tagRange or the Lockdown ending breaks it. Done: that Lockdown lets you in (`Lockdown.grantPass`) | Refused (`LiveOnly`): a pocket has no Lockdown, and the offline owner cannot answer it |

`Config.Gear`: `enabled` (true), `maxLevel` (5), `upgradeCostGrowth` (1.8: level L costs `price` x 1.8^(L-1)),
`coilGraceSeconds` (0.5) and `items.<gearId>` with `price`, `cooldownSeconds`, `asyncCharges`
(floored; 0 for the lockpick) and the effect sizes above. A key with a `<key>PerLevel` partner is
`key + perLevel x (level - 1)` (`GearRules.value`, level clamped to 1..maxLevel). Every effect is
shorter than its own cooldown, so a player has at most one smoke and one decoy out (spec).

| Item | Price | Cooldown (s) | Effect at level 1 | Per level |
| --- | --- | --- | --- | --- |
| `grapple` | 2,500 | 20 | range 24, maxRise 6 | cooldown -2, range +3 |
| `smoke` | 2,100 | 35 | 5 s, radius 8, tagRangeShare 0.5 | cooldown -2, +0.5 s, radius +0.5 |
| `decoy` | 2,400 | 30 | 5 s at 12 studs/s | cooldown -2, +1 s |
| `speedCoil` | 3,000 | 40 | 4 s, +15% | cooldown -2, +0.5 s, +4% |
| `lockpick` | 5,000 | 90 | pick 8 s, range 6, moveTolerance 2 | cooldown -5, pick -1 s |

Async charges: 0 at level 0 (not owned), 1 per raid from level 1, 2 from level 5 (`asyncCharges` 1 + 0.25 per level, floored). Prices
and sizes are launch guesses: economy tunes prices, raid tunes effects.

Studio only: `ServerStorage.GearTestHook` (`level <0-5>|off`, `use <gearId> [x y z]`, `reset`,
`status`, `switch <grapple|smoke|decoy|speedCoil|lockpick|all> on|off|default`, alias `lockpick on|off|default`)
overrides levels and the gear switches in server memory for playtests (`all` = `Config.Gear.enabled`;
`src/Server/Raid/GearSwitches.luau`, read by both `UseGear` and `UpgradeGear`); it never writes a profile,
Config or `Config.Flags`. UpgradeGear honours a switch override only when `DataService.persistence()` is
`"Memory"`, so a Studio override can never write gear to the test store. `GearSwitches.active()` needs
`RunService:IsStudio()`, and `GearSwitches.set(` is called only from `Gear.luau`'s test hook (source-guarded by
`GearSwitchesSource.spec`). The grapple's line-of-sight and ground probe skip parts with `CanCollide` false.

## Replays

Raid replays (`src/Shared/Replay.luau`, pure; `src/Server/Raid/ReplayStore.luau`). A replay never
affects a raid's result: saving runs on its own thread, inside `pcall`, and a failure only warns.
Every async raid is recorded (P1.4b, `Raid/AsyncRaid.luau`): the raider's server position from
the 10 Hz raid tick (so one frame per 0.2 s), plus `Grab` (species id), `Drop` (why), `Trap`
(trap kind), and a closing `Escape`, `Timeout` or `Tag` (`RaidRules.replayEndEvent`). Origin is
the pocket den's floor-top centre and `startedAt` is server time (`workspace:GetServerTimeNow()`)
at entry. Every end, Retreat and Left included, hands it to `ReplayStore.save` (never `saveNow`).

Format version 1, `"R1.<frames>.<events>"`, printable URL-safe base64 plus `~` and `.`:

- One raider track at `Replay.HZ` (5) frames per second; frame `i` is `startedAt + i / 5`.
  Positions are relative to the pocket den origin, quantized to `Replay.QUANTUM` (0.5 studs), so
  every decoded position is within 0.25 studs of the recorded one, with no drift.
- Frames are zigzag varints of the delta from the previous frame (the first from the origin);
  `dy` is written only when non-zero, and `~n` is n frames standing still. A missed server tick
  is interpolated, so the frame index is always time.
- Events: kind `Grab`, `Drop`, `Tag`, `Trap`, `Escape` or `Timeout`, with a frame index and an
  optional arg (`[%w_]`, at most 32 characters: species id, trap kind, guard id).
- Bounded: at most `Replay.MAX_FRAMES` (1000) frames and 64 events. A 3-minute raid is about
  1.8 KB. `Replay.decode` returns nil for anything malformed and never errors.
- A new format bumps `Replay.VERSION` and the prefix. Decoders keep reading every older version
  still inside the 7-day lifetime.

Storage: DataStore `RaidReplays` (the profiles' mode, D-019: in memory under `Memory`).

| Key | Value |
| --- | --- |
| `Replay_<raidId>` | `{ v, raidId, raiderUserId, defenderUserId, startedAt, savedAt, data }`, saved with both userIds as the key's user ids |
| `Index_<raiderUserId>` | `{ [raidId]: savedAt }` of that raider's replays |

- Lifetime: served for 7 days (`Replay.LIFETIME_SECONDS`) after `savedAt`, refused after.
- Cleanup is a lazy per-raider sweep. Each save updates the raider's index first
  (`Replay.indexAfterSave`: drops expired entries and the oldest past 64), then writes the replay,
  then deletes the dropped replays. A failed index write skips the replay, so every stored
  replay is indexed. An expired replay found on a read is deleted too.
- raidId must pass `Replay.isRaidId` (`[%w_-]`, at most `Config.Escrow.maxRaidIdLength`).

`Net.Requests.GetReplay` is `(raidId) -> Net.ReplayPayload?` (`{ raidId, version, raiderUserId,
defenderUserId, startedAt, data }`), limited by `Net.Limits.GetReplay` (3 per 10 s) and one call
at a time per player. Only the raider and the defender named in the stored record (written by the
server from its own raid state) get it; anything else, including a missing, expired or unsaved
replay, returns nil. The client decodes `data` with `Replay.decode`.

## Live loss rules

Live steals only (D-031, amended by D-034, D-036, D-037). They replace the daily count cap for
live steals; async raids keep `Config.Limits.maxLossesPerDay` (D-031). `lossesToday` still
counts every loss, live and async. Values live in `Config.LiveRaid` (table above).

1. **Post-loss safety.** After a live loss, nobody can grab from that den for
   `postLossSafetySeconds`. RaidService keeps the timer in server memory, never persisted. A
   grab is also refused while any carry from that den is under way (carried, or in escrow and
   not settled).
2. **Same-pair limit.** At most `maxStealsPerPairPerDay` live steals per UTC day by one raider
   from one owner, counting the owner's `pairRaidsToday` entry for that raider plus their steals
   still in flight.
3. **Value-based daily protection.** A loss is the stolen critter's `Economy.critterRate` at the
   debit (its mutation, the defender's rebirths, where it sat). The day's **base** is
   `Economy.denRate(defender)` when the first loss's grab was accepted (the record's
   `liveBaseRate`, D-034), or just before its debit when the record has none. The base never
   changes that day. The den is protected while

   `liveLossRateToday >= protectionLossShare × max(liveLossBaseRate, Economy.denRate(den now))`

   and at the escrow debit the `max` also includes the record's `liveBaseRate` (D-037). So:
   - The base is a floor: shrinking the den never lowers the line.
   - Refilling the den (including `Economy.autoPlace`, D-027) raises the line and can lift
     protection; a shrink during a carry cannot make that carry's debit take nothing.
     Protection can switch off and on during the day; only the UTC day roll clears it.
   - The rate is the whole unboosted `denRate`: pads, plus the Vault at
     `Config.Income.vaultMultiplier`. Inventory and Guard count for nothing, and boosts never
     change protection (D-032).
   - The steal that crosses the line lands; nothing after it does while the line holds.
4. **Escrow.** Live steals move critters through `Escrow.luau` via `EscrowService.transferLive`,
   on two profiles loaded in one server (only async debits cross servers, P1.1). The rules are
   checked at the grab and again at the debit. A live debit that takes nothing grants nothing
   (Escrow invariant 5, D-033).

Profile fields, both belonging to `lossDay` and reset to nil when the day rolls
(`RaidRules.resetDailyIfNeeded`, on load and before every debit). Missing means no live loss
today, so the den is not protected; no migration and no `SCHEMA_VERSION` bump, and
`Profile.spec` checks an old save:

| Field | Meaning |
| --- | --- |
| `liveLossBaseRate: number?` | The day's base (rule 3); the protection line's floor |
| `liveLossRateToday: number?` | The summed Glow/s of the critters lost to live steals today |

Pure rules in `RaidRules` (the server always decides):

- `liveProtected(profile, now)`: read-only; true when `lossDay` is today and rule 3's line
  holds, on the profile as it is at the call.
  Used by `canGrabLive` (every hold frame) and RaidService's `LiveProtected` attribute and steal
  prompts (every 0.5 s). A NaN in either field, or in the den's rate, counts as protected; a
  missing field means not protected, however small the den.
- `liveProtectedAtDebit(profile, now, grabRate?)`: the same with `grabRate` (the record's
  `liveBaseRate`) in the `max`. Only `Escrow.debitDefender` calls it, with the targeted critter
  still in the den. A `grabRate` that is not a finite number >= 0 counts as none
  (`Escrow.create` refuses those anyway, via `Escrow.checkLiveBaseRate`).
- `recordLiveLoss(defender, critter, now, grabBaseRate?)`: called by `Escrow.debitDefender` for a
  Live debit that takes a critter, before the critter leaves the profile. On the day's first
  loss it sets the base from `grabBaseRate` when that is a finite number >= 0, else from
  `denRate`; then it adds the critter's rate. Errors if the critter is already gone.
- `liveGrabReadyAt(lastLiveLossAt)` = `lastLiveLossAt + postLossSafetySeconds`, on the input's
  clock.
- `canGrabLive` does not check `maxLossesPerDay`. After `CritterBusy` it refuses with
  `LiveProtected`, then `PairLimit`, then `PostLossSafety` (when `inFlightForOwner > 0`, or when
  `now < liveGrabReadyAt(lastLiveLossAt)`, which also refuses a NaN). `lastLiveLossAt` is an
  optional `LiveGrab` input on `now`'s clock; nil means no loss this server session.

Approach check (F06 fix round 1): `src/Shared/MoveWatch.luau` (pure) keeps a movement budget per
player, sampled by RaidService from the root part at 10 Hz and again when a grab is requested. It
refills at `approachMaxSpeed`, holds `approachMaxSpeed x approachLagSeconds + approachSlackStuds`
studs, and each sample pays the X/Z distance moved; a sample that overdraws it is a jump and sets
`blockedUntil = now + approachBlockSeconds`. A respawn (new root part) starts a fresh watch and
Lockdown's push-out calls `MoveWatch.shift`, so neither counts.

Server moves: `MoveWatch.shift(dx, dz)` moves the last sample by what the server moved (Lockdown
push-out); `MoveWatch.rebase(x, z, now)` follows a server placement with no charge;
`MoveWatch.block(untilAt)` refuses grabs until a time. `RaidService.serverMove(player, move)` (given
to Gear and AsyncRaid as `api.serverMove`) first samples the client's own leg (a teleport before a
grapple is charged), runs `move`, then shifts by the server's delta. Call sites: the grapple's
PivotTo, and AsyncRaid's pocket entry, trap send-back, send-home and test gate. Plot assignment
(DenWorldService) uses `RaidService.serverMoved`, a rebase after the fact. Revenge arrival
(MatchmakingService) goes through `serverMove` (`MatchmakingService.setServerMove`, set by
RaidService). A new character is placed by DenWorldService, which calls
`RaidService.characterPlaced` right after: a fresh watch anchored at the den spawn and blocked for
`spawnGraceSeconds`. The client's position is never rebased for free: every later sample is
charged, so a teleport inside the grace still blocks grabs for `approachBlockSeconds` after it.

`canGrabLive` takes the optional
`recentJump` and, after `OutOfRange`, refuses with the new reason `TooFast`. The client has no
text for it yet (it falls back to its generic refusal).

RaidService measures the grab-time base, `Economy.denRate(ownerProfile)`, when it accepts the
grab request (before the hold starts and before `BeingRaidedLive` reaches the owner), and passes
it as `transferLive`'s last argument on every attempt. It shows the state with the display-only
den attributes `LiveProtected` and `LiveGrabReadyAt` (Replicated attributes).

## Raid onboarding: new-player shield and tutorial den (P2.6r, D-063, D-064)

- **New-player shield** (Appendix C step 6). `Config.Protection.newPlayerLiveShieldSeconds` (30
  min): `RaidRules.canGrabLive` refuses `NewPlayerShield` while the den owner's `createdAt` is
  younger (`RaidRules.newPlayerShielded`; a corrupt `createdAt` reads as an old account). It comes
  right after the owner checks, is absolute (revenge does not break it), and hides the den's steal
  prompts. It only protects the new player's den; they can still steal. Nothing is saved. Async
  raids need nothing new: new-player protection (48 h, `RaidRules.protectedUntil`) already keeps
  them out of `Matchmaking.pickCandidates` and fails `RaidRules.canRaid` at `StartRaid`.
- **Tutorial den** (Appendix C step 4, `Raid/TutorialDen.luau`). A server-owned den with no
  defender profile and one `Economy.TUTORIAL_CRITTER_SPECIES` critter, built for a player only
  while `RaidRules.tutorialDenOpen(Profile.onboardingStatus(profile))` (the next step is
  `stealHome`) and `IncomeService.tutorialCritterAvailable(player)`, and destroyed when either
  stops. Placement: on the street in front of the player's own den, den-local
  (`Plots.Layout.tutorialX`, `tutorialZ`) = (0, 42), radius `tutorialRadius` 5
  (`Plots.tutorialPosition`), clear of the 8 dens, the plaza, lamps and props (tested); about 4
  parts. Grab: its pad's `StealPrompt`, a server-timed hold, `RaidRules.canGrabTutorial` (its own
  player only, still open, not busy, `Config.LiveRaid.grabRange`), `Net.Limits.GrabCritter`.
  Carry: the live carry rules (`carryWalkSpeed`, `carryStep`) with no owner (no tag), no Lockdown,
  no live loss rule and no kill switch. Escape into the player's own den calls only
  `IncomeService.grantTutorialCritter(player)` (no Escrow; it claims `stealHome` itself, once per
  player ever, so it cannot be farmed). `RaidEnded` without `reason`: a drop is
  `{ raidId = "", escaped = false }` like a live drop; the escape is
  `{ raidId = RaidRules.TUTORIAL_RAID_ID ("tutorial"), escaped = <granted>, speciesId, glow = 0 }`.
  `"tutorial"` is never an escrow raidId or a replay.

## Replicated attributes

Attributes the server sets on Instances so clients can draw state without a remote. All are
server-written and display-only:

- The server keeps the authoritative state in its own tables. It never reads `CarryingUid`,
  `CarryingSpecies`, `LockdownUntil`, `LockdownReadyAt`, `LiveProtected` or `LiveGrabReadyAt`,
  and no gameplay or data decision ever comes from an attribute.
- Clients must never be trusted for them. A client can change an attribute locally; the change
  does not replicate and must never matter.
- Times are server time from `workspace:GetServerTimeNow()`, so every client reads one clock.

| Instance | Attribute | Type | Meaning |
| --- | --- | --- | --- |
| Player | `Plot` | number | Plot index of the player's den; absent when they have none |
| Player | `CarryingUid` | string | uid of the critter being carried (`"tutorial"` for the tutorial den's); `""` (or absent) when not carrying |
| Player | `CarryingSpecies` | string | Species id of that critter; `""` (or absent) when not carrying |
| Player | `TutorialDenPosition` | Vector3 | Top of the player's tutorial den pad while it is open (guidance); absent otherwise (P2.6r) |
| Player | `EggPrice` | number | What Buy Egg costs this player now (0 = free rescue egg); follows onboarding step and rescue state |
| Player | `RaidLogSeenAt` | number | Unix seconds the player last opened their raid log, as of this session's profile load; 0 = never |
| Den Model `Den<plot>` | `Plot` | number | The den's plot index |
| Den Model | `OwnerUserId` | number | Owner's userId; 0 when unowned |
| Den Model | `LockdownUntil` | number | When the current Lockdown ends; absent or past = none active |
| Den Model | `LockdownReadyAt` | number | When the owner can start the next Lockdown; absent or past = ready |
| Den Model | `LiveProtected` | boolean | `RaidRules.liveProtected` for the owner now: no live steals while true. Can flip during the day (D-036); false from the UTC day roll; absent = false |
| Den Model | `NewPlayerShieldUntil` | number | When the owner's 30-minute new-player shield ends (D-063); absent once over |
| Den Model | `LiveGrabReadyAt` | number | When grabs reopen after the den's last live loss (`RaidRules.liveGrabReadyAt`, D-031); absent or past = open |
| Pad Part | `PadIndex` | number | The pad's number |
| Model `workspace.TutorialDens.TutorialDen<userId>` | `OwnerUserId` | number | The one player who can use this tutorial den (P2.6r) |
| Critter Model | `CritterUid`, `SpeciesId`, `Tier` | string | Which critter this model draws |
| Critter Model | `PadIndex`, `OwnerUserId` | number | Where it sits and whose it is |

## Eggs

`Config.Economy.eggMaxTier` is the highest tier a bought egg can hatch. Tiers up to it keep
their `Config.EggOdds` ratios, renormalized to sum to 1 (`Economy.rollTierUpTo`). It was
`"Uncommon"` through Phase 1 (Common 0.6875, Uncommon 0.3125); Phase 2 raised it to `"Mythic"`
(D-003, P2.4), so a bought egg hatches at the published `EggOdds` weights (Common 55%, Uncommon
25%, Rare 12%, Epic 6%, Legendary 1.8%, Mythic 0.2%), tested in `Config.spec`. Secret critters are
event-only and never in `EggOdds`. The rescue egg rolls from its own Common-only table (from
P0.4b) and ignores `eggMaxTier` (decision D-004).

**Onboarding egg price** (decision D-070, P2.6f, issue #146). `Config.Onboarding` is a new,
additive table:

| Key | Type | Value | Meaning |
| --- | --- | --- | --- |
| `Config.Onboarding.buyEggPrice` | whole number of Glow, at least 0 | `10` | What a paid egg costs while the player's next onboarding step is `buyEgg` |

`Economy.paidEggPrice(denLevel, onboarding: Net.OnboardingStatus?)` is the price of a paid egg for
this player now: `buyEggPrice` when `onboarding.complete == false` and `onboarding.nextStepId ==
"buyEgg"` (`Economy.ONBOARDING_EGG_STEP`), otherwise `Economy.eggPrice(denLevel)`. Normal price for
a nil, finished or skipped status (saves from before onboarding read as finished), any other next
step, a malformed status (NaN `step` included), or a `buyEggPrice` that is not a whole number at
least 0 and below the normal price. `Economy.eggCost(profile, onboarding?)` and
`Economy.buyEgg(profile, now, roll, onboarding?)` take the same optional status (omitted = normal
price). The server passes `Profile.onboardingStatus(profile)` (Economy cannot require Profile) and
reports `buyEgg` right after a paid egg hatches, before analytics or the den push, so the
discount is one egg per player, ever. Same odds as any paid egg (`eggMaxTier`); the rescue egg and
its check (`Economy.isRescueEgg`, against the normal price) are unchanged. Clients showing an egg
price read `DenState.eggPrice` / the `EggPrice` attribute (see the DenState contract above) and
never compute it; the station's `ProximityPrompt.ObjectText` is set on the server. Numbers:
`lune run tools/sim/onboarding.luau`.

Glow is earn-only at launch (D-028, amended by D-030): no product ever grants Glow directly.
Robux-bought Glow multipliers (VIP, and the "Lantern Night" server boost from D-029) only
multiply Glow earned in play, and they follow the Robux-linked rule in the next section: they
never apply to a player whose PolicyService info restricts paid random items. Glow buys eggs, so
Glow packs would make every egg a paid random item; they ship only in the Phase 2
paid-randomness mini-phase with on-screen odds, PolicyService region checks and a reviewer
audit. Egg odds are shown on screen for every egg from Phase 0, from Economy's odds helpers
(Config.EggOdds after the eggMaxTier renormalization; rescue egg: Common 100%).

## Robux-linked Glow multipliers

Decision D-030. Lantern Night is a Glow multiplier. All Robux-bought Glow multipliers (VIP 1.5×,
Lantern Night) are Robux-linked. For a player whose PolicyService info restricts paid random
items, they never apply: VIP keeps its non-Glow perks; other players' Lantern Nights don't boost
them; so their Glow stays earn-only and eggs stay purchasable for them. Egg odds are shown
everywhere. Both products are gated on the reviewer policy audit and the PolicyService check in
P2.8. Bonuses stack additively (Config.Boosts). The policy check must fail closed: if
PolicyService can't be read for a player, treat them as restricted (no Robux-linked
multiplier). The multiplier is computed by Economy (pure, tested) and applied through
Economy.accrue's factor (economy's P0.12).

The restriction is `ArePaidRandomItemsRestricted` in the player's PolicyService info.

`Economy.glowBoostFactor({ vip, lanternNight, paidRandomRestricted?, purchasesEnabled })`
(type `Economy.GlowBoostInputs`) turns a player's boosts into one factor. The fields are named,
not positional, so the two policy booleans cannot be swapped. It returns 1 (no boost) when:

- `paidRandomRestricted` is not `false`. `true` or nil both count: nil means PolicyService
  has not answered or could not be read, and that fails closed.
- `purchasesEnabled` is not `true`. Callers pass `Config.Flags.purchases`, the kill switch.
- `vip` or `lanternNight` is missing or not a boolean, or the inputs are not a table.

Otherwise it returns 1 + `vipGlowBonus` (if `vip`) + `lanternNightGlowBonus` (if
`lanternNight`), added together. Every input comes only from the server: the restriction from
PolicyService, VIP ownership from MarketplaceService, and Lantern Night from the server's own
timer. None ever comes from a client request.

Values live in `Config.Boosts`:

| Key | Launch value | Meaning |
| --- | --- | --- |
| `vipGlowBonus` | 0.5 | VIP pass: +50% Glow (1.5× on its own) |
| `lanternNightGlowBonus` | 0.5 | Lantern Night: +50% Glow for everyone in the server who isn't restricted |
| `lanternNightSeconds` | 900 | How long one Lantern Night lasts (15 min) |

Additive means VIP plus Lantern Night is 1 + 0.5 + 0.5 = 2.0×, not 1.5 × 1.5. Adding or removing
a key is a contract change; `Config.spec` checks the keys and that every value is non-negative.

## Purchases

P2.8 (decisions D-028, D-029, D-030, D-032, D-061). Nothing sold is random, nothing grants Glow
for Robux, and nothing sells back a stolen critter. Everything is off while
`Config.Flags.purchases` is false.

### Catalog: `Config.Purchases` (additive Config table, D-059)

| Key | Meaning |
| --- | --- |
| `vipBoostsOffline` | `false` (D-061 (2)): VIP's Glow bonus counts online only; the offline gap accrues at 1. `true` pays the gap at the VIP factor on join (never Lantern Night) |
| `autoCollectSeconds` | 30: how often the auto-collect pass banks stored Glow while online |
| `passCheckBackoffSeconds` | `{ 2, 5, 15, 45, 120, 300 }`: retry delays after a failed pass-ownership check |
| `currentEventId` | the event the event pass is sold for; `""` = none, so not offered |
| `passes.<key>` | `{ id, price, robuxLinked, offerRestricted }`: `vip`, `vaultSlot`, `autoCollect`, `raidScout`, `denTheme`, `gearSkin`, `escapeEmote` |
| `products.<key>` | the same plus `kind` (`Economy.PRODUCT_KINDS`: `shield`, `lanternNight`, `eventPass`, `accessory`) and, for accessories, `accessoryId` (a permanent save key in `PlayerProfile.accessories`) |

- `id` 0 = not created in the Creator Dashboard: never offered, granted or checked.
- `robuxLinked`: the item raises or protects Glow. Its effect applies only to a player whose
  PolicyService `ArePaidRandomItemsRestricted` is known `false`; restricted or unknown fails
  closed. For VIP only the Glow bonus is linked (`glowBoostFactor`).
- `offerRestricted`: whether a restricted (or unknown) player is offered it at all. A receipt for
  an item the player may not get answers `NotProcessedYet` and grants nothing.
- Reversing a D-061 default is one value: an item's `robuxLinked` or `offerRestricted`, or
  `vipBoostsOffline`. `Purchases.spec` pins the audit: every Glow-raising item is `robuxLinked`,
  Lantern Night and VIP (D-065) are not offered to restricted players, no product kind is random
  or grants Glow.
- Pass ownership: `UserOwnsGamePassAsync` at join (an ERROR counts as not owned for now and is
  retried after each `Config.Purchases.passCheckBackoffSeconds` delay, `Economy.passCheckDelay(retry)`,
  until the player leaves; once the list is used up it keeps retrying at the last interval (300 s),
  one thread per pass, no cap; a later success grants the perks; a clean "not owned" is final), and after `PromptGamePassPurchaseFinished`
  only once `UserOwnsGamePassAsync` confirms it (a few retries; still false = not owned).

Pure rules (Economy): `purchaseOffered(item, policy)`, `perkActive(item, owns, policy)`
(policy = `{ paidRandomRestricted?, purchasesEnabled }`), `productById(productId)`,
`vaultCapacity(profile, extraVaultSlots?)` and `place(..., isLocked?, extraVaultSlots?)` (the
vault slot pass adds an unsaved slot; a lower capacity never moves a critter out of the Vault),
`extendLanternNight(endsAt, now)` (a purchase extends a running Lantern Night by
`lanternNightSeconds`; the bonus never stacks).

### Glow factor state

`Economy.GlowFactorState` = `{ inputs = { vip, paidRandomRestricted?, lanternNightUntil }, joined }`,
one per player in IncomeService. The factor is derived from the inputs at each moment, never
stored. `Economy.changeGlowInputs` (only called by `IncomeService.setGlowInputs`) accrues at the
old inputs, then applies a change; a bad value fails closed (`vip` false, restriction unknown, no
Lantern Night). `Economy.accrueBoosted`: the first accrue of a newly loaded profile pays the
offline gap at `offlineGlowFactor` (1 at launch) and marks it joined; later ones pay the online
factor, split at `lanternNightUntil` when the period spans it, so Lantern Night ends without a
timer. A new state starts with the restriction unknown, so the factor is 1 until PolicyService
answers. IncomeService does the final accrue in `DataService.onProfileReleasing`.

### ProcessReceipt

`Economy.processReceipt(steps)` orders the steps; PurchaseService supplies them:

1. `Profile.hasReceipt`: a redelivery grants nothing, and answers `PurchaseGranted` only after
   `DataService.saveNow` confirms saved data holding the receipt, else `NotProcessedYet`.
2. May it be granted now (known product, `purchaseOffered`, the grant possible: a shield below
   the stack cap, an event running and its pass not owned, a valid accessory id)? No:
   `NotProcessedYet`, nothing written.
3. `Profile.recordReceipt`: false here is bad input (step 1 caught redeliveries):
   `NotProcessedYet`, nothing granted.
4. The grant, in the same step as the record, no yield between.
   If the grant returns false or errors, `steps.undo` removes the receipt and the answer is
   `NotProcessedYet`. A refusal at step 2 is `warn`ed and logged as `purchase_refused`.
5. `DataService.saveNow` confirming `receipts[PurchaseId]` in the saved data, then
   `PurchaseGranted`; a failed save is `NotProcessedYet`.

Before step 1, while the player is in the server, PurchaseService waits up to 60 s for the
profile to load and, for a first grant of a Robux-linked product, for the PolicyService read to
finish, then fetches player and profile again. Roblox may redeliver only at join, before the
load (which waits for a dead server's lock after a forced shutdown). The player gone, the profile
still not loaded, or an error anywhere: `NotProcessedYet`. `IncomeService.refresh` after a grant
runs on its own thread, so it can never turn a saved grant into `NotProcessedYet`.
`Purchases.spec` simulates forced shutdowns at every step with redeliveries: each purchase is
granted exactly once.

### Shop offers

`Net.Requests.GetShopOffers` `() -> ShopOffers` (P2.8c, additive), served by PurchaseService,
`Net.Limits.GetShopOffers` 3 per 10 s. `ShopOffers = { policyKnown: boolean, offers: { ShopOffer } }`,
`ShopOffer = { key, kind, id, price }`: `key` the `Config.Purchases` key, `kind` `"pass"` or the
product's kind, `id` the Creator Dashboard id to prompt, `price` in Robux. The list is
`Economy.shopOffers(Config.Purchases, policy, ownsPass, { shieldUntil, eventPasses }, now)`: every
item `purchaseOffered` allows, minus passes the player owns, the event pass while `currentEventId`
is `""` or when the player already holds that event's pass, and the shield when buying it would not
add its full `Config.Shield.purchasedSeconds` under `maxStackSeconds` (`Economy.shieldAddsFullTime`);
the last two arguments are optional (omitted: no such filter). The receipt check (`canGrant`) is
unchanged and still refuses a shield only at the cap. Passes first, then
products, each sorted by key. It waits up to 10 s for the player's PolicyService answer, then
answers either way: a restricted player, or one whose policy is still unknown (`policyKnown`
false), never sees a Robux-linked item unless its `offerRestricted` is true (D-061, D-065; at
launch only `denTheme`, `gearSkin`, `escapeEmote`). Purchases off, or every id still 0: empty.
Ask again after a purchase; the server re-checks everything at the receipt anyway.

### Lantern Night announcement

`Net.Pushes.ServerAnnouncement` fired to each client with kind `"LanternNight"` and payload
`{ buyerUserId: number, buyerName: string (display name), endsAt: number (unix seconds),
boosted: boolean }` on every purchase (start or extension), and once to a player who joins while
one runs (after their PolicyService read, naming the latest buyer). `boosted` (P2.8c, additive) is
whether the +50% applies to that recipient: purchases on and their policy known unrestricted. A
client must not claim a boost, or show a buy button, when it is false. The boost lives in the
server's memory; a shutdown ends it.

## Tradeability

`Critter.untradeable: boolean?` (decision D-005) marks a critter that can never be traded or
gifted, such as one from a rescue egg. Missing means tradeable, so this optional field needed no
migration and no `SCHEMA_VERSION` bump; `Profile.spec` checks that an old save reads as
tradeable.

- `Profile.isTradeable(critter, now)` is the minimum check: false if `untradeable` is set, or
  while `stolenLockUntil` is in the future. Trading adds its own rules when it is designed (e.g.
  no trade back to the critter's previous owner, which would be ransom).
- Any future trading or gifting code must refuse a critter for which `Profile.isTradeable` is
  false. The `reviewer` checks for this on every trading or gifting PR.
- Raids are not trades: escrow moves an untradeable critter like any other, and the flag survives
  the transfer (tested in `Profile.spec`).

## Critter personality

`CritterSpecies.personality: string` (decision D-038) is one or two lowercase words (each word
letters, optionally one hyphen inside), such as
`"smug"`, naming the one expression a critter's art shows. It is static design data in
`Data/Critters.luau`, never persisted, so adding it needed no migration. The asset pipeline turns
it into the expression line of every prompt (`tools/assets/build_prompts.luau`); game code may
show it as flavor text but must not branch on it.

`CritterCatalog.validate()` enforces the style bible: every species has one, at most
`CritterCatalog.MAX_SHARED_PERSONALITY` (6) species share one, and none uses a word in
`CritterCatalog.FORBIDDEN_PERSONALITY_WORDS` (sad, crying, injured, frightened and similar).
The same words are refused in `idle`, which feeds the den idle animation. `validate(list?)` takes
an optional species list so tests can check that it rejects bad data.

## Generated critter meshes (F20)

`Data/CritterModels` entries may carry `mesh` + `texture` (a generated MeshPart, no rig) and an
optional `yaw: number?` (degrees; turns a mesh whose front is not -Z, default 0). `CritterView`
scales a mesh so its largest dimension equals the tier's placeholder size times
`Config.CritterMesh.fitFactor` (additive key, now 2.05), stands it with its bottom on the pad
(pivot bottom centre) and applies tier glow and the four mutations as for placeholders. A MeshPart
with a TextureID ignores `Color`, so Golden clears the TextureID and recolours, Haunted uses
Transparency, Moonlit a ForceField shell and Shiny particles. A load failure keeps the placeholder.

- `fitFactor = 2.05` (was 1, then 1.6): round 2 raised it because the den critter read small at ~13
  studs. The widest mesh is an Uncommon at 2.4 studs across at factor 1 (wick_cat; X extents measured
  from `CritterTemplates` / 1.6), so at 2.05 it is 4.92 studs and leaves 1.08 studs to the next pad
  (pads are 6 apart across a row, 7 between rows; 2.08 is the limit for 1 stud). Cap 2.2. Rare and
  above have no meshes yet and a larger `placeholderSize`: re-measure when they get meshes.
  Carried critters and the tutorial den use the same builder and size.
- Fill light (additive keys): every mesh critter gets one `PointLight` "FillLight" on an Attachment
  `fillLightHeight` (1.5) studs above its top, colour `fillLightColor` ("#BFE3FF", the style-bible
  cool moonlight), `fillLightBrightness` 1.5, `fillLightRange` 14. The tier PointLight sits inside
  the mesh and barely lit it. Cost: one dynamic light per placed mesh critter, no map lights (the
  F18 map budget of 12/16 is unchanged). Placeholders get no fill light.
- Meshes are made with `CollisionFidelity = Box` and `RenderFidelity = Automatic` (no per-mesh
  collision geometry; the parts never collide).
- A texture that fails to load or is moderated is not detected: the mesh draws untextured (plain
  grey/default colour). That is accepted; swap the ids in `Data/CritterModels` to fix a species.
- `CritterView.prefetch` loads at most 4 models at once, retries a failed load twice (3 s, then 6 s)
  before the one `warn`, and calls `onReady({speciesId})` once per half-second batch of arrivals.
- Client hook: once a model has loaded, the server puts a script-free copy in
  `ReplicatedStorage.CritterTemplates.<speciesId>` (a Model, anchored, PrimaryPart set, pivot at the
  bottom centre, already scaled to the tier size and turned by `yaw`; no tier glow, light, particles,
  label or mutation). A species with no entry or a failed load has no child: the client keeps the
  old art for it. The folder appears when the first model loads (use `WaitForChild` with a timeout,
  and `ChildAdded` for later arrivals). Clone it into a ViewportFrame; do not parent the original.
