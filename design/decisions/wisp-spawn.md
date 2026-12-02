# Decision: wisp spawn interval (F15 fixlist item 52, F23)

Date: 2026-12-01. Decided by the producer (designer) from the playbook while the owner is away
(**decided by producer, owner may overturn**). One Config value, no new keys, one line to revert.

## The decision
`Config.Events.list[1].wisps.spawnEverySeconds`: **20 -> 12**. Everything else stays:
`maxAlive = 6`, `lifetimeSeconds = 60`, `pickupRange = 6`, the odds table, `raidShards`,
`dailyShardCap = 600`, both shop prices.

## The problem
- `evidence/F23-A.md`: spawns every ~20.2 s, untouched life 60.1 s, so at most 3 wisps are alive
  (60 / 20). `maxAlive = 6` is never reached.
- There are exactly 6 `WispSpawn` markers (`Plots.Layout.wispSpotCount = 6`, a 15-stud ring around
  the plaza centre), and a wisp only spawns on a free marker. At 20 s, half the ring is empty.
- `evidence/first-timer-22.md`: no wisps in the den area in the first ~60 s; 3 appeared later;
  the Faint wisp is hard to see on the dark plaza from the default camera.

## Why 12 and not 10 or 20
- **12 s:** about 5 alive untouched (60 / 12), so 5 of the 6 markers hold a wisp. The ring looks
  populated from anywhere on the plaza, and one marker stays free, so a spawn is never skipped for
  lack of a spot. `maxAlive = 6` stays what it should be: a safety ceiling, not the pacing control.
- **10 s:** 6 alive untouched fills every marker and the cap at the same moment. With a 1 s event
  tick, the spawn and the oldest wisp's expiry land on the same tick, and `EventService` sets
  `nextSpawnAt` before `spawnWisp` returns early on a full cap, so some spawns are silently lost
  and the real rate drifts between 5 and 6 a minute. It also gives the largest pace jump (below).
- **20 s (keep):** the EV is fine, but half the ring is empty and the first-timer saw nothing.
- **What spawn rate does not fix.** Wisps exist only on the plaza ring, never near dens, and the
  first-timer was in the den area. The main fix for "none in the first minute" is the other half of
  item 52: a brighter or bigger Faint wisp with a beam or billboard sparkle (world-builder) and a
  "+N Moon Shards" toast on each pickup. 12 s helps once the player reaches the plaza; it does not
  replace those.

## EV estimate (note 21: sum value x chance; compare with a normal day)
Shards per wisp: 0.75 x 1 + 0.20 x 3 + 0.05 x 10 = **1.85** (unchanged).

Per-player model (proposed, the same one the GDD used): in a busy server an active player gets
about 25% of the server's wisps (the GDD's 0.75 a minute at 3 a minute), plus about 10 shards an
hour from raid escapes. More spawns mean more wisps per player in direct proportion, so this is
the upper estimate; contested wisps and plaza time can only lower it.

| | 20 s (before) | **12 s (chosen)** | 10 s (rejected) |
|---|---|---|---|
| Wisps spawned per server per minute | 3 | **5** | 6 |
| Alive at once, untouched | 3 | **5** | 6 (cap and every marker) |
| Wisps per active player per minute | 0.75 | **1.25** | 1.5 |
| Wisp shards per hour | 83.3 | **138.8** | 166.5 |
| Raid shards per hour | 10 | **10** | 10 |
| **Total shards per hour (active player)** | **93** | **149** | **177** |
| One Moon Egg (60) | 39 min | **24 min** | 20 min |
| The Midnight Mew (400) | 4.3 h | **2.7 h** | 2.3 h |
| Daily cap (600) reached after | 6.4 h | **4.0 h** | 3.4 h |
| Plaza camper alone (every wisp, 1.85 x spawns) | 333 / h, cap in 1.8 h | **555 / h, cap in 1.1 h** | 666 / h, cap in 0.9 h |

The GDD's "about 95 an hour" was this same model rounded (83.25 + 10 = 93.25).

**Normal-day comparison** (sim median player, about 44 minutes a day, `economy-pace.md`), over
the three main days of the 54-hour window:

| | 20 s | **12 s** |
|---|---|---|
| Shards a day | 68 | **109** |
| Moon Eggs over the event | about 3.4 | **about 5.5** |
| Mew reached by median play | no (205 of 400) | **no (327 of 400)** |

Each Moon Egg is one normal egg with a 1.44x mean mutation multiplier, about 26.6 x 1.44 = 38
Glow/s expected. About 2 extra eggs over the event is about 80 Glow/s expected for a median
player, against about 1,500 Glow/s for a day-9 den in the sim. That is small, as the GDD said.

## Why the pace is still what the GDD and the economy spec intend
- **The ceiling does not move.** The daily cap (600 a UTC day) bounds the event, not the spawn
  rate. The Friday 22:00 to Monday 04:00 window touches 4 UTC days, so the most anyone can earn is
  2,400 shards (the Mew plus about 33 Moon Eggs) at 20 s and at 12 s alike. Only the hours needed to
  reach it change.
- **The Mew's effect on rebirth does not move.** The GDD's gate (`event-secret-day9`) grants the
  Mew at a fixed day, so its result (median first rebirth day 12.3) does not depend on shard pace.
  That check still runs before the window opens.
- **The intended shape holds** (proposed reading of the GDD's EV section, which gives point
  estimates, not a band): a Moon Egg within about one session (sim sessions are 10-25 minutes;
  24 min is at the top), the Mew needs dedicated weekend play beyond the median (2.7 h, and a
  median player still falls short), and the cap needs heavy play (4 h of active play, or about
  1 h of plaza camping, which is exactly what the cap is for).
- **Sources and sinks stay close** (note 21). The Moon Egg is an unlimited sink at 60 shards, so
  the extra shards do not pile up, and shards never convert to Glow.

## Playbook
`Playbook/21 Economy and Balancing.md`: rule 3 (event rewards in a separate event currency,
spent only in the event shop), rule 5 (tunables are Config data), "Expected value before every
event" (sum value x chance, compare an event day with a normal day), "Event: elevate sources and
sinks together and keep them close", and step 7 of the procedure (EV before; hourly and same-day
data during; compare with the week before and after).

## Files that change (not done here; the designer does not touch `src/`)
- `src/Shared/Config.luau` line 366: `spawnEverySeconds = 20` -> `12`. Value only, no key change,
  so `docs/contracts.md` needs no edit (line 730 lists keys, not values). `Events.luau` validation
  accepts any positive number.
- `design/GDD.md` line 391 ("one every 20 seconds" -> "one every 12 seconds"), line 476 (the Config
  sketch), lines 416-418 (EV: "about 1.25 wisps a minute ... about 139 shards an hour, plus about 10
  from raids, about 149 an hour; a Moon Egg about 24 minutes, the Mew about 2.7 hours").
- `tests/SCENARIOS.md` line 42 ("A new wisp about every 20 ...") -> about every 12 s, at most 5
  alive untouched (tester's file).
- Re-run the F23-A spawn log once (200 s): expect spacing about 12 s and 5 alive at steady state.

## To revert
Set `spawnEverySeconds` back to 20. No saved field depends on it; nothing is published.

## For the owner
- **Prices:** unchanged (Moon Egg 60 shards, Mew 400 shards). No Robux anywhere in the event.
- **Odds:** unchanged (Faint 75%, Bright 20%, Haunted 5%; Moon Egg mutations unchanged). The panel
  already reads the same table the server rolls.
- **Children:** the event gets about 1.6x more generous per hour, which lowers time pressure on a
  limited Secret: the Mew takes about 2.7 h of active play instead of 4.3 h. The daily cap and the
  per-event maximum are unchanged, shards never expire, and nothing is paid. If you want the Mew to
  stay a ~4-hour goal, the one-value lever is its price (about 600 shards at 12 s); the GDD notes
  that a higher price mostly locks children out within a 54-hour window, so that is not proposed.
- **Assumption (proposed):** the 25% per-player share in a busy server is the GDD's guess, not a
  measurement. Check it with `event_wisp_collected` hourly during the first event (note 21 step 7)
  and compare with the week before and after.
