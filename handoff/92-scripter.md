# Handoff 92 - scripter, F23 Haunted Moon (night events)

## What changed
- New pure `src/Shared/Events.luau`: activeEvent, withWindow, isOpen, rollWisp/rollMutation, shards/bought/shardsToday, grantShards (daily cap), canBuy, buy (one block), state, validateConfig, allowlists.
- New `src/Server/Services/EventService.luau` (last in Main order): clock, Lighting/Atmosphere/Sky snapshot+restore, wisps on `WispSpawn` parts (nearest eligible player, recentJump refused, cap-aware), `onEscape` raid shards, `GetEventState`, `BuyEventItem`, `EventChanged` push, Studio `EventTestHook`, analytics.
- `Config.Flags.events = false`; `Config.Events` (Haunted Moon, dates 0/0, music id 0); `Types.PlayerProfile` optional fields moonShards, eventBuys, eventShardsToday; `Net` types, 2 requests, 1 push, limits 5/5.
- DataService: `grantEventShards`, `buyEventItem` (only writers). StudioFlags: `eventsOn()`. RaidService: `recentJump`, passes isRevenge to `RaidEvents.succeeded` (new 3rd arg, hook inside the counted-once branch). DenWorldService + `Plots.wispSpots()`: 6 hidden tagged markers under World.WispSpawns.
- Analytics: currency MoonShards, flows WispShards/RaidShards/EventShop, events event_started_seen/event_wisp_collected/event_item_bought; `design/ANALYTICS.md` rows added.
- `docs/contracts.md`: kill-switch row, profile fields, new "Night events" section. Needs a reviewer pass (contract change).
- Specs: new Events.spec, EventServiceSource.spec; Config.spec, FlagRules.spec, Plots.spec, Analytics.spec, RaidOnboarding.spec updated.
- `tools/sim/economy.luau`: scenario `event-secret-day9` + event check.

## Sim
`lune run tools/sim/economy.luau 60 event-secret-day9`: median first rebirth day 24.7 (current) -> 11.4 with a Secret at day 9. Lands BEFORE day 12: the sim prints RAISE MEW PRICE. I did not change the price; producer decides (Config only, `shop.midnight_mew.price`, record in DECISIONS.md).

## Force the event on in Studio (during Play, server context, ServerStorage attributes)
`StudioEvents = true` and `StudioEventOpen = "haunted_moon_1"` (optional `StudioEventSeconds`, `StudioEventNow`). `StudioFlagOff_events = true` wins. Clear with nil. `ServerStorage.EventTestHook:Invoke("grant", userId, n)` / `("state", userId)`.

## Verified
Four commands clean: Lune 834/0, stylua, selene 0, luau-analyze clean. Rojo live-synced; 13 changed files matched by length+hash. Play smoke: event started, Lighting changed (Brightness 2.5 -> 1.2, fog 900 -> 600), 6 markers, a wisp spawned, hook grant 400 ok, client BuyEventItem Mew ok then `Limit`, bad id -> UnknownItem; clearing the override restored Lighting and removed wisps. No errors (only the known 203785492 asset warning). Play stopped.

## Caution
ProfileStore reported "data will be saved": the Play smoke ran on the real test-game profile (userId 11086525754). It now holds 0 shards and one Midnight Mew in Inventory from my test grant and buy. Remove it if unwanted.

## Left / open
- Pickup by walking not exercised (no character walk in smoke); wisp pickup, raid shards (+5/+8), cap at midnight and the Moon Egg buy are for the playtester.
- Music and the event panel are client work (ui-builder). No Wisp_* art in ServerStorage.EventAssets (greybox balls used). No Mew mesh.
- Dates, `events = true` and music id: owner, at the week-two publish.
- I did not touch DECISIONS.md (it shows modified from another agent) or features.json.

## Follow-up: Mew glowPerSecond 12,000 -> 4,000
- `Data/Critters.luau` midnight_mew glowPerSecond 4000 (price stays 400). Sim warning text now says "LOWER THE EVENT SECRET GLOW/S".
- `Catalog.spec` failed: `CritterCatalog.TIER_GLOW_RANGE.Secret` was {10000, inf}. I changed it to {3001, inf} (just above Mythic's 3000). Review that rule change.
- Sim (60 players): median first rebirth day 12.3 with the day-9 Secret (current 24.7). At or above 12, no warning; below the 14-16 aim, so the producer may want 3,000 (not run).
- Four commands clean (Lune 834/0); Studio hash check: Critters 15556/3471360602, CritterCatalog 5927/918659705 (see reply).

## Follow-up: music id and the 203785492 warning
- `Config.Events` Haunted Moon `music.id` = 1840868658 (approved row in assets/LEDGER.md; the Config.spec ledger check passes). Config.spec now pins that id; contracts line updated. Studio hash match Config 17789/4174642516. Lune 843/0, stylua, selene, luau-analyze clean.
- `rbxassetid://203785492`: not in src, assets/, docs or design, and no property in the edit-mode place holds it (searched Sky, texture, sound and mesh properties). It is not ours; most likely an engine default (a default Sky or particle texture) that fails to load as the wrong asset type. Harmless, no fix made; to trace it, check which instance loads it in a Play client.

## Review 21 fixes
1. `RaidService.recentJump` now samples the player's position first (`sampleMove`, like the grab path), then reads the watch. EventService pickup: `if not ok or jumped then return nil` (a failed check refuses).
2. Lighting: `snapshot = snap` is set before any write, each key saved just before it changes. `startEvent` runs `applyLighting` under pcall. `stopEvent` restores under its own pcall, then despawns, then clears `active`, then pushes. A failed restore keeps the snapshot and `tick` retries it.
3. Nits: item lookup (with `break`) and refusal before `DataService.buyEventItem`; every refusal returns the real balance (`balanceOf`); IsStudio source guard now requires `not ...IsStudio() then return` or `IsStudio() and` before the read; contracts: raid-shard once-per-raid comes from the callers, recentJump samples, Mew 4,000 Glow/s and Secret range {3001, inf}. Contracts re-checked against every F23 Net/Types/Config change: covered (the ARCH line is design/, not edited).
4. New source specs for 1, 2 and the buy order. Lune 847/0, stylua, selene, luau-analyze clean. Studio hashes match (EventService 24533/279006829, RaidService 48095/1330159655).
5. Play smoke (forced event): a teleport onto a wisp was refused (shards 42 -> 42, wisp stayed), then after the jump block it paid once (43). Flag-off (`StudioFlagOff_events`) restored Brightness 2.5 and fog 900, removed wisps and EventAtmosphere. Overrides cleared, Play stopped. Only the known 203785492 warning. Same profile caveat as before: the test profile now holds a few more shards.
