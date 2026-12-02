# Raid Night — game design

The design contract. Only the `designer` and the owner edit this file. Idea score, market
scorecard and weakest points are in the vault: `Games/Raid Night/Design Doc.md`. Tuning numbers
are in `src/Shared/Config.luau`; where a number appears here it is a summary, and Config wins.

Rewritten on 2026-11-30 from `docs/archive/design-summary.md` and the Phase 2 gate report, in the
shape the playbook's designer uses. On 2026-11-30 the producer settled every line that was
marked "proposed" (owner's delegation, `DECISIONS.md`). Those lines now read **decided by
producer, owner may overturn**. Prices are still the owner's: every Robux price here is
**proposed, owner sets**. The things the owner should look at first are under "For the owner"
at the end.

## Pitch
A steal-and-collect game where your den earns, and gets raided, while you are offline.

- **Genre:** "Steal a..." / base-raiding collection (playbook note 13, genre 6).
- **Reference game:** Steal a Brainrot (**decided by producer, owner may overturn**). It is note
  13's example for this genre, and note 12's 20% rule needs one named reference.
- **The 20% that differs:** raids happen while the defender is offline, and the raid log and a
  notification name the raider so the defender comes back for revenge.
- **Fantasy:** steal (**decided by producer, owner may overturn**). Note 12 defines the fantasy
  as the main verb, and every loop step leads to or from a steal.
- **Unique mechanic:** async raids in a pocket copy of an offline den inside the raider's own
  server, plus a revenge raid that ignores the shield once and pays +10% loot.
- **Hardest system:** moving a critter between two players' saves exactly once (escrow).
- **Audience:** phone first, then PC. Everyone the steal genre reaches, which on Roblox means
  mostly children of about 9 to 15, plus teens and adults (**decided by producer, owner may
  overturn**). So everything is built to be safe for players under 13: cartoon theft only, no
  urgent wording, real timers only, no expiring currency. Notifications reach opted-in players
  aged 13+ only, so the in-game raid log must carry the revenge hook for everyone else (notes
  22, 23, 43).

## Core loop
Collect critters → den earns Glow, even offline → raided while away → raid log and notification
→ raid back or raid others → upgrade den and defenses → collect more.

- **Tension:** heavier critters are rarer and slower to carry; the owner can tag a carrier to
  make them drop; lockdown closes the den for 45 seconds; stored Glow is stealable until collected.
- **Rolls (server only, odds on screen):** egg tier and species. Mutations (Shiny ×1.5,
  Moonlit ×2, Haunted ×3, Golden ×5) are **event-only at launch**: normal eggs hatch without a
  mutation, which is what the code does today, and the night event's Moon Egg rolls them
  (**decided by producer, owner may overturn**). Every table is in "Economy spec" below.

## First session
Built and timed in Studio at 60 seconds from join to first steal (single client).

| When | What happens |
|---|---|
| 0:00–0:30 | Spawn in your den at night. A free egg hatches straight away |
| 0:30–1:00 | Place the critter, watch Glow tick up, first collect |
| 1:00–1:30 | Buy a second egg with Glow (10 instead of 400, once) |
| 1:30–3:00 | Guided steal from a tutorial den next door; the critter is a one-time untradeable grant |
| 3:00–3:30 | Critter home, celebration, raid log explained in one line |
| 3:30–6:00 | First den upgrade (500 Glow, about 3 minutes of income), then the next egg (400) |
| After | 30-minute live shield, then 48-hour new-player protection |

The notification opt-in is not asked here; it comes after the first real raid.

**Open against the playbook (note 20):** the first reward should land within 10 seconds. The
free egg is immediate, but nobody has measured the seconds to the hatch on a phone. The
`first-timer` agent measures it (feature F02).

## Progression
- Den level raises pads from 6 to 30. Seven critter tiers, 40 launch critters.
- Traps on a grid; critters can be assigned as guards (guards earn nothing).
- Gear, bought and upgraded with Glow: grapple, smoke bomb, decoy, speed coil. The lockpick is
  built but **switched off at launch** (`Config.Gear.items.lockpick.enabled = false`; **decided
  by producer, owner may overturn**). Lockdown is the defender's one active defense, and the
  genre treats the base lock as a core system (note 13). A pick that opens it after 8 seconds (4
  at level 5) empties it, and the two-client gear checks have never been run (note 90: don't
  launch with bugs).
- Vault: critters in it are never stealable in async raids and earn 50%.
- Bag: unplaced critters earn nothing and can't be stolen (`design/decisions/bag-storage.md`, decided by producer, owner may overturn).
- Pace: den level 40 in the first week, first rebirth in weeks 3 to 4. The ladder and the reasons
  are in "Economy spec".

## Reasons to return
| When | Reason |
|---|---|
| Day 2 | Storage fills (8-hour cap at den level 1); the raid log on login; revenge |
| Day 7 | The weekly night event: one weekend each week, data only. The first is "Haunted Moon" (section below) |
| Day 28 | The first rebirth lands between day 20 and day 27 (median), with a +50% Glow multiplier and a second vault slot. Each weekly event has one limited Secret critter. The collection screen shows how many of the 40 launch critters you own, for status only, with no Glow bonus at launch so the economy sim stays true (**decided by producer, owner may overturn**) |
| Bring a friend | At launch: join a friend's server and raid each other's dens live; every steal between you writes a revenge entry, and the pair limit (2 a day) keeps it a rivalry, not a grind. After launch: a "Friends" row in the raid portal that lists friends' offline dens and still respects shields, protection and the pair and loss limits, plus an invite button (**decided by producer, owner may overturn**) |
| Week-two update | The first night event, Haunted Moon (section below). No paid summons |

Why these (notes 22 and 50): Roblox now reads days 1, 2–7 and 8–28 separately, so each window
needs its own hook. Den level 40 lands inside days 2–7 and the first rebirth inside days 8–28.
Note 22 asks for "progression that takes weeks" and for the week-two update to be planned before
launch. Note 50 names "friend bonus, invite button" as the co-play fix.

**Notifications:** one per player per day is the platform limit (note 43), and it goes to the
"first critter lost" revenge notification, which names the raider. The optional storage-full
notification stays **off** (`NotificationRules.ENABLED_CATEGORIES.storage = false` in
`src/Shared/NotificationRules.luau`, the value today; **decided by producer, owner may
overturn**). It would spend the day's one send on a "collect before you lose it" nudge. Most
players are children, and note 43 bans false time pressure in notifications. The revenge message
is the 20% that makes this game different.

## Raid rules
| Rule | Launch value |
|---|---|
| Loot per async raid | 1 critter + 25% of stored Glow |
| Shield after a successful raid | 4 hours |
| Critters lost per day (async) | 3 maximum |
| New-player protection | 48 hours, or den level under 5 |
| Same-pair limit | 2 raids per day |
| Revenge | Ignores shield once, +10% loot |
| Live steal | Critter only. Den safe for 60 seconds after a loss; 2 per pair per day; daily protection once losses reach 50% of the den's Glow per second |

## Economy spec
Playbook note 21's checklist, filled in. Values are summaries of `src/Shared/Config.luau`, which
includes the F17 changes below once the scripter lands them.

### Currencies
| Currency | Kind | For | Robux? |
|---|---|---|---|
| Glow | Soft | Eggs, den upgrades, gear | Never sold. Robux can only multiply Glow earned in play (VIP, Lantern Night) |
| Moon Shards | Event | The event shop only | Never sold, never boosted by anything bought with Robux |

There is no premium currency: Robux buys passes and products directly. That keeps the game at
note 21's limit of two currencies.

### Sources and sinks
| | What | Rate or price |
|---|---|---|
| Source | Critters on pads | Species Glow/s × mutation × rebirth multiplier, into `stored` (stealable) |
| Source | Critters in the vault | 50% of the pad rate, never stealable in async raids |
| Source | Offline income | Same rate, up to the storage cap: 8 h + 15 min per den level above 1 |
| Transfer | Raid loot | 25% of the defender's stored Glow (+10% on revenge). It moves Glow between players and creates none |
| Sink | Den upgrade | 500 × 1.35^(level − 1) |
| Sink | Egg | 400 × 1.26^(level − 1) (was 150 × 1.32^(level − 1); F17). The onboarding egg is 10, once |
| Sink | Gear | Level 1 price, then price × 1.8^(level − 1) up to level 5. Smoke 2,100, decoy 2,400, grapple 2,500, speed coil 3,000 (F17 moves smoke and decoy up so every item still costs 2+ eggs at den level 5) |
| Event | Moon Shards | In: wisps and raid escapes during an event. Out: the event shop. Never converts to or from Glow |

**Multipliers.** Glow/s = species base × mutation (1–5) × placement (pad 1, vault 0.5, guard
and bag 0) × rebirth (1 + 0.5 × rebirths) × boost factor. The boost factor adds inside its own
group: 1 + VIP 0.5 + Lantern Night 0.5, so the most it can be is 2.0. VIP counts only online, and
both boosts fail closed for players whose PolicyService info restricts paid random items. The
storage cap uses the unboosted rate, so a boost fills storage faster but never deeper.

**Biggest balance.** One run to den level 50 spends about 3.5 billion Glow on the den. With
rebirths and a Secret critter, balances stay below 1e12, far under the 2^53 limit (note 21), so
plain numbers are fine. Display uses K, M and B suffixes, and each boundary is tested.

### F17: pace after Mythic eggs (decided by producer, owner may overturn)
**Choice:** option 1 from the Phase 2 gate report, with the egg price at 400 × 1.26^(level − 1),
plus smoke 2,100 and decoy 2,400. Config changes (old → new): `Economy.eggPriceBase` 150 → 400,
`Economy.eggPriceGrowth` 1.32 → 1.26, `Gear.items.smoke.price` 1500 → 2100,
`Gear.items.decoy.price` 2000 → 2400. Full reasoning, the sim's required output and the fallback
sweep: `design/decisions/economy-pace.md`. The other three options were rejected:
- **Option 2**, doubled Legendary and Mythic odds, makes progression faster, the wrong way, and
  changes the published odds.
- **Option 3**, no change, reaches den level 40 on day 2.7 and then has a 19-day flat stretch.
- **Option 4**, egg tiers unlocked by den level, needs new code, a Config contract change and a
  sim change. It stays the lever to use after launch if the funnels show a wall.

**Targets** (median sim player, 2–3 sessions a day of 10–25 minutes, about 44 minutes a day):

| Milestone | Target (median) | Accept | About this much play |
|---|---|---|---|
| First den upgrade | 3 min after onboarding | under 5 min | first session |
| Den level 5 | first session | first or second session | under 30 min |
| Den level 40 | day 4.7 | day 4.0–6.0 | about 3.4 h (2.9–4.4 h) |
| First rebirth eligible (level 50 + a Legendary or better) | day 23.8 | day 20–27; at least 54 of 60 sim players within 120 days; 0 stuck at max level | about 17.4 h (14.6–19.7 h) |

The day figures were measured by #138's run of `tools/sim/economy.luau`. The play hours are
estimates from the sim's player model. The F17 scripter run prints the real numbers, and they go
into F17's evidence.

**Why** (notes 21, 22, 90):
- Note 22 asks for progression that takes weeks and measures days 2–7 and 8–28 separately:
  den level 40 lands in the first, the first rebirth late in the second.
- Note 90 lists "a game that can be finished in 10 minutes" as a mistake.
- Note 21's first-session hypotheses are still met by the cheap early steps: the 10-Glow egg at
  about 0:35, the first den upgrade at about 3 minutes, a new tier of egg luck on every
  purchase.
- Note 21 also says rebirth may be tuned live: "if the first rebirth feels late, lower the unlock
  tier". Here that is `Economy.rebirthMinTier`, from "Legendary" to "Epic", one Config value.

### Upgrade ladder (note 21's minutes-to-afford, in this game's terms)
Here, "minutes to afford" means minutes of den income, not minutes played, because the den also
earns while offline. Reference Glow/s is the design's target den at that level: the usable pads
filled with what the published egg odds give a player who keeps the best critters. It is a
target, not a measurement; the sim's "Glow/s on reaching" column is the check, and a gap of
under 50% either way is acceptable.

| Den level | Pads | Cost to the next level | Egg price here | Reference Glow/s | Minutes of income to afford | Den Glow spent to reach this level |
|---|---|---|---|---|---|---|
| 1 | 6 | 500 | 400 | 3 | 2.8 | 0 |
| 2 | 6 | 675 | 504 | 5 | 2.3 | 500 |
| 3 | 7 | 911 | 635 | 8 | 1.9 | 1,175 |
| 4 | 7 | 1,230 | 800 | 12 | 1.7 | 2,086 |
| 5 | 8 | 1,660 | 1,008 | 20 | 1.4 | 3,316 |
| 10 | 10 | 7,446 | 3,201 | 120 | 1.0 | 19.8k |
| 15 | 13 | 33.4k | 10.2k | 300 | 1.9 | 94k |
| 20 | 15 | 150k | 32.3k | 600 | 4.2 | 426k |
| 25 | 18 | 671k | 103k | 1,000 | 11.2 | 1.9M |
| 30 | 20 | 3.01M | 326k | 1,500 | 33.5 | 8.6M |
| 35 | 23 | 13.5M | 1.03M | 2,000 | 112 (1.9 h) | 38.6M |
| 40 | 25 | 60.5M | 3.28M | 2,500 | 404 (6.7 h) | 173M |
| 45 | 28 | 271M | 10.4M | 3,000 | 1,508 (25 h) | 775M |
| 49 | 30 | 902M | 26.3M | 3,500 | 4,293 (72 h) | 2.58B |
| 50 | 30 | max: rebirth | 33.1M | — | — | 3.48B |

How to read it:
- The early levels get cheaper in minutes because every egg raises income faster than the 1.35
  cost step. Most players reach level 5–10 in the first session.
- From level 30 the time to afford each level grows about 1.3× per level, which is the top of
  note 21's 1.1–1.4 range. Levels 40–50 hold most of the time before the first rebirth. That is
  the days 8–28 stretch, where raids, revenge and the weekly event carry the sessions.
- The reference Glow/s column is the design's ceiling, not a prediction. At those rates level 40
  would take about 24 hours of den income, about a day and a half, but the sim measured day 4.7, so
  the real median den earns well below it around levels 30–40 (eggs and raids take a share, and
  pads fill with Commons first; this is an inference, and the sim's "Glow/s on reaching" column
  shows the real figure). The play-time ladder below is the one to check.

### Play-time ladder (note 21's minutes-to-afford, in minutes of play; decided by producer, owner may overturn)
Note 21's ladder counts minutes to afford each step and the running total. This game also earns
offline, so this table counts **minutes of play**: what the median sim player (2–3 sessions a day
of 10–25 minutes, about 44 minutes a day) has played when each step is affordable, at the F17
prices. "Sim day" is days since the UTC midnight before the first session, as
`tools/sim/economy.luau` measures it.

| Step | Price (Glow) | Minutes of play for this step | Cumulative play | Sim day | Basis | Accept |
|---|---|---|---|---|---|---|
| Free first egg hatched (rescue egg) | 0 | 0.2 | 0:10 | first session | Note 20; F02 measures it | under 0:10 |
| Onboarding egg | 10 | 0.4 | 0:35 | first session | `design/decisions/first-collect-wait.md` | under 1 min |
| First full-price egg | 400 | 1.5 | about 2 min | first session | By hand: 400 ÷ about 5 Glow/s from three starter critters | under 4 min |
| First den upgrade (level 2) | 500 | 1.5 | about 3.5 min | first session | By hand: 500 ÷ about 6 Glow/s | under 5 min after onboarding |
| First gear item (smoke bomb) | 2,100 | about 2 at level 5 income | not in the sim | day 1 | The sim buys no gear | — |
| Den level 5 (8 pads) | 3,316 in total | about 11 | about 15 min | about 0.7 | Estimate | first session, under 25 min |
| Den level 10 (10 pads) | 19.8k in total | about 25 | about 40 min | about 1 | Estimate | by day 1.5 |
| Den level 20 (15 pads) | 426k in total | about 45 | about 1.4 h | about 2 | Estimate | by day 3 |
| Den level 30 (20 pads) | 8.6M in total | about 65 | about 2.5 h | about 3.4 | Estimate: 1.3× per level back from level 40 | by day 4 |
| Den level 35 (23 pads) | 38.6M in total | about 12 | about 2.7 h | about 3.7 | Estimate, same rule | — |
| **Den level 40 (25 pads)** | 173M in total | about 45 | **about 3.4 h** | **4.7** | Measured by #138; the F17 run replaces it | **day 4.0–6.0 (2.9–4.4 h)** |
| Den level 45 (28 pads) | 775M in total | about 170 | about 6.3 h | about 8.6 | Estimate: 1.3× per level on from level 40 | — |
| **First rebirth eligible:** den level 50 and a Legendary or better | 3.48B in total, plus eggs at 33.1M each at level 50 | about 665 | **about 17.4 h** | **23.8** | Measured by #138; the F17 run replaces it | **day 20–27 (14.6–19.7 h); at least 90% of sim players within 120 days; 0 stuck** |

How to read it:
- Only the two bold rows are pass marks for F17. The estimates are for orientation. When the F17
  sim run lands, its "Day reached" and "Hours played" columns replace every estimate here.
- Play time is the sim day × 43.75 minutes (2.5 sessions × 17.5 minutes) after the first session.
  Most of each day's Glow is earned offline, so one minute of play late in the game is worth hours
  of den income.
- The first four steps are in the first session, so note 21's first-session hypotheses still hold
  (first purchase under 30 seconds after the first Collect, first den upgrade within 3–5 minutes).
  The first rebirth is set at weeks, not note 21's first-session guess, because it is the day-28
  return reason (note 22). That is flagged for the owner.
- Levels 40–50 take about 14 of the 17 hours. That is where raids, revenge and the weekly event
  carry the sessions.

### Rebirth rule
- **Unlock:** den level 50 and at least one Legendary-or-better critter owned
  (`Economy.rebirthMinTier`).
- **Resets:** Glow, stored Glow, and den level back to 1 (pads back to 6; critters on lost pads
  go to the bag).
- **Keeps:** every critter and all gear.
- **Gains:** +50% Glow per rebirth (linear: 1.5×, 2.0×, 2.5×…) and +1 vault slot.
- **Soft cap:** none at launch. Note 21's square-root cap is the fix if a player passes about 10
  rebirths (6×).
- **Second run:** estimated at roughly two thirds of the first, because income is ×1.5 and the
  best critters return at once. The sim stops at the first rebirth, so this is a proposal to
  measure, not a measured number.

### Every roll and its odds
All rolls run on the server from one table, and the odds panel reads the same table.

| Roll | When | Odds | Paid? |
|---|---|---|---|
| Egg tier | Every Glow egg | Common 55%, Uncommon 25%, Rare 12%, Epic 6%, Legendary 1.8%, Mythic 0.2% | No (Glow is earn-only) |
| Species | After the tier | Even within the tier: Common 10 species at 10% each, Uncommon 9 at 11.1%, Rare 8 at 12.5%, Epic 6 at 16.7%, Legendary 4 at 25%, Mythic 2 at 50%. Secret critters are never in eggs | No |
| Rescue egg | A player with no critters and too little Glow | Common 100% (then an even species roll) | No (free) |
| Tutorial critter | Onboarding steal | Fixed: Dusk Mouse | No (free) |
| Mutation | Moon Egg during an event only | None 50%, Shiny 30%, Moonlit 13%, Haunted 6%, Golden 1% | No (Moon Shards are earn-only) |
| Moon wisp | Event wisp spawn on the plaza | Faint (1 shard) 75%, Bright (3) 20%, Haunted (10) 5% | No |

Nothing random is ever sold for Robux, or for a currency that Robux can buy (note 21's disclosure
rule never applies). Even so, every roll shows its odds, as CLAUDE.md requires.

### Robux products against grind time
At the point each is likely bought (note 21: price in time saved):
- **VIP**, online only: +50% of online income. The sim player is online about 44 minutes a day
  and the den earns for 14–18 hours a day offline (up to the storage cap), so VIP is worth about
  +2–4% of a day's Glow.
  That is a pricing question for the owner (see "For the owner").
- **Shield** (8 h): protects up to 8 hours of stored Glow and one critter from async raids.
- **Lantern Night:** 15 minutes at +50% is 7.5 minutes of the buyer's online income, and the same
  for everyone in the server. Its value is social.

### Telemetry and tunables
- **Telemetry:** every Glow source and sink is logged through `AnalyticsService` (built). Moon
  Shards get the same treatment (F23).
- **Config, not code:** egg odds, prices and growth, storage, rebirth unlock and step, gear,
  boosts, raid limits, event tables.

## Monetization
Protection, convenience, status and social moments. Never ransom. Glow is earn-only. No
Robux-bought randomness, ever. Nothing sells a stolen critter back. Robux-linked Glow multipliers
never apply to players whose PolicyService info restricts paid random items. Few passes (note 23:
"keep passes few"; note 90: "making everything a game pass"). Every price below is **proposed,
owner sets**; the product designs are **decided by producer, owner may overturn**.

| Product | Type | Price (Robux) | The pain it removes | Scope |
|---|---|---|---|---|
| VIP | pass | 399 | Slow income | Launch: +50% Glow online (built). After launch: the perks below |
| Vault slot | pass | 199 | Choosing between a favourite's income and its safety | Launch (built) |
| Auto-collect | pass | 149 | Walking back to collect while busy raiding | Launch (built) |
| Shield | product | 49 | Being raided while away | Launch (built) |
| Lantern Night | product | 149 (range 99–199) | Slow income, for the whole server for 15 minutes; buyer announced | Launch (built) |
| Raid scout | pass | 249 | Raiding blind | After launch |
| Starter pack | one-time product | 99 | A new player's first loss once protection ends | After launch (week two) |
| Event pass | product, per event | 199 (Config holds 399 today) | Missing the event's look | After launch, only once event cosmetics exist |
| Den theme, gear skin, escape emote, accessories | pass / product | 149 / 99 / 49 / 25–149 | Status | After launch |
| Timer skips | product | none | Nothing to skip | Not planned (below) |

**Auto-collect doesn't break the game** (note 90's warning about this pass). It banks Glow only
while the owner is online, and async raids only target offline dens. Offline storage stays
stealable, so the day-2 storage hook and the raid stakes stay whole.

**VIP perks.**
- *Launch:* +50% Glow while online. Built, Robux-linked, fails closed.
- *After launch:* a gold "VIP" name tag above the head and on the raid log, revenge and outcome
  cards, and a gold den sign. Status only.
- *Never:* PvP power. That means no lockdown, tag, carry or cooldown changes, no extra raids, and
  no extra loot.
- *Restricted players:* VIP stays hidden from them (D-065) because its main perk is the Glow
  bonus they can't receive.

**Raid scout (after launch).**
- 4 raid targets per portal visit instead of 3 (`Matchmaking.candidates` + 1 for owners).
- Each target card shows the den's trap count and the tier of its best stealable critter.
- It gives information and choice only: loot, odds and raid rules are unchanged.
- It is Robux-linked: it can raise Glow indirectly, so it is hidden from and inactive for
  restricted players, as Config already says.

**Timer skips: not planned.**
- The only timers today are PvP and protection timers: shields, the lockdown cooldown, gear
  cooldowns, new-player protection, pair limits, revenge windows and loss caps. Selling a skip on
  any of them sells raid power or breaks a protection (note 23: "sell convenience and cosmetics,
  not raw power").
- If a pure waiting timer is added later (an egg incubator, say), design a skip then.
- Never skip someone else's shield or protection.

**Event pass (after launch).** A cosmetic bundle tied to one event:
- *Contents:* the event's den lights, a title on your name tag ("Moon Thief" for Haunted Moon),
  and one critter accessory (a moon halo), all kept forever.
- *Never:* Moon Shards, a shard boost, odds changes or critters. If Robux could boost shards,
  shards would count as a currency that Robux can buy, and the Moon Egg would become a paid
  random item.
- *Config once built:* `products.eventPass.robuxLinked = false` and `offerRestricted = true`,
  because it is cosmetic.
- *Until the cosmetics exist:* not sold. Its id stays 0, so it is never offered, and the event
  runs without it.

**Starter pack (after launch, with the week-two update).** Note 23 says always have one.
- *Price:* 99, one per player. A real 72-hour window from the player's first join (profile
  `createdAt`), with a HUD button that shows the true time left and never restarts.
- *Contents, none random and no Glow:*
  - 1 permanent extra vault slot, saved on the profile (not the pass);
  - 1 Lantern Night;
  - 1 Shield (8 h) applied when the player chooses, from a "Use shield" button.
- *Value:* about 397 Robux of items for 99, roughly 75% off.
- *Pain removed:* the first loss when new-player protection ends at 48 hours.
- *Restricted players:* hidden, because two of its items are Robux-linked.
- *Wording:* "View pack", never "GET IT NOW" (note 23).

**First purchase under 10 Robux (after launch, note 23).** A 1-hour Shield at 9. It needs
per-product shield seconds in Config.

## Week-two update: Haunted Moon (F23)
**Decided by producer, owner may overturn.** A weekend night event, built once as a data-driven
system so later events are new data only (notes 22 and 50: plan the week-two update before
launch; limited-time items and mutations; note 21: a separate event currency and an EV estimate
first).

**Name.** "Haunted Moon", not the earlier plan's "Blood Moon". The content maturity
questionnaire asks about blood, and the game targets the lowest label: cartoon theft and tagging
only.

**When.** A window in data: Friday 22:00 UTC to Monday 04:00 UTC (54 hours, which covers the
weekend in the Americas and Europe) of week two after launch. The event is on while
`startsAt <= now < endsAt`. The window ships in data with the week-one update, so it switches on
by the clock with no code and no publish on the day. A kill switch turns it off at once.

**What changes while it runs.**
- **Look and sound:** a Lighting preset (deep violet night, a large pale moon, purple fog) and
  one music track. It is applied when the event starts and restored when it ends. The track must
  be marked "approved" in `assets/LEDGER.md`; with id 0, no music plays.
- **Moon wisps:** wisps spawn on the shared plaza on one server clock: one every 12 seconds, at
  most 6 alive, each lasting 60 seconds. Walking through one gives Moon Shards to the first
  player the server sees within range. The odds are on the event panel: Faint (1 shard) 75%,
  Bright (3) 20%, Haunted (10) 5%, so 1.85 shards per wisp on average. The server rolls the kind
  at spawn.
- **Raid shards:** +5 shards for each successful escape, live or async, and +8 for a revenge
  escape. These come on top of normal loot.
- **Daily cap:** 600 shards per player per UTC day, a safety cap against farming.
- **Normal eggs don't change** during the event, so the Glow economy holds.

**Event shop** (Moon Shards only; it opens only while an event runs):

| Item | Price | Limit | What |
|---|---|---|---|
| Moon Egg | 60 shards | none | Normal tier and species odds, plus a mutation roll: None 50%, Shiny 30%, Moonlit 13%, Haunted 6%, Golden 1%. The odds panel shows both tables |
| The Midnight Mew (Secret, 4,000 Glow/s) | 400 shards | 1 per player per event | A fixed purchase. No luck involved |

- **Leftover shards** carry over to the next event, and the shop is closed between events. Shards
  never expire, so there is no "spend it or lose it" pressure on children (note 22's FOMO
  caution).
- **The Mew is a normal critter once owned.** It is stealable from pads (the vault protects it)
  and moves only through escrow. The shop never sells a stolen one back, and the limit counts
  purchases, not ownership, so a robbed player cannot rebuy it that event.

**EV estimate** (note 21: do this before every event).
- *Shards:* an active player picks up roughly 1.25 wisps a minute in a busy server (about 139
  shards an hour), plus about 10 an hour from raids. That is about 149 an hour. A Moon Egg takes
  about 24 minutes of event play, the Mew about 2.7 hours.
- *Moon Eggs:* each is one normal egg with a 1.44× mean mutation multiplier. That is small next
  to a level-40 den's upgrades (60M each).
- *The Mew is the big source:* 4,000 Glow/s on a pad or 2,000 in the vault (where the sim, and
  most players, put their best critter). That is 1.5× the best Mythic (Eclipse Wyrm, 2,600) and
  the top critter in the game. A day-9 den in the sim earns about 1,500 Glow/s at level 44, so
  the Mew in the vault, with the old best critter moving to a pad, takes it to about 3,650: income
  roughly 2.4×. It also counts as "Legendary or better" for the rebirth gate.
- *Sim result at the first rate (2026-12-01):* at 12,000 Glow/s (6,000 in the vault, income
  about 5×) the median first rebirth moved from day 24.7 to day 11.4, before the day-12 floor.
  The sim grants the Mew at a fixed day, so the shard price cannot change this number, and the
  54-hour window means a higher price would mostly lock children out of it rather than delay it.
  The rate is the lever. Decided by producer: 4,000 Glow/s, price unchanged at 400 shards.
- *Sim result at 4,000 (2026-12-01, 60 players):* median first rebirth at **day 12.3**, against
  24.7 with no Mew. That clears the day-12 floor but is under the 14–16 aim the two-point fit
  predicted (about day 15). The producer keeps 4,000: a lower rate brings a Secret down to Mythic
  level (best Mythic 2,600, Mythic range tops at 3,000). The Secret glow range in
  `CritterCatalog` is now 3,001 and up. If a re-run before the window opens lands under 12, lower
  the rate toward 3,001 (decided by producer, owner may overturn).
- *Rule:* before the window opens, the scripter runs the sim scenario `event-secret-day9` (one
  Secret granted at day 9, median first-rebirth day recorded) with the event's Secret row as it
  will ship. If the median lands before day 12, **lower that Secret's `glowPerSecond` in
  `src/Shared/Data/Critters.luau`** (data only) and re-run until it is day 12 or later; aim for
  day 14–16. The shard price is not the lever: the sim grants at a fixed day, and the event is
  too short for price to move the grant day much. The same check runs for every future event
  Secret.
- *Not checked by the gate (proposed, information only):* a player who joins during the event
  could get the Mew in their first days. A grant-at-day-2 sim row would show that case; it does
  not block the event, because their rebirth still needs den level 50.

**Day-28 link.** Each weekly event names one limited Secret. Re-running the Mew is allowed until
new Secret species exist; a new Secret is a new `eventOnly = true` row in
`src/Shared/Data/Critters.luau`, which is data.

**Not in this event (scope):** no event pass sale (no cosmetics yet), no paid anything, no new
mechanics beyond wisps, no leaderboard.

**Data a scripter needs** (one-time build, then data only):
```lua
-- Config.Flags
events = false, -- kill switch for every event; on for the week-two build once tested

-- Config.Events
Events = {
	dailyShardCap = 600,
	list = {
		{
			id = "haunted_moon_1", -- permanent save key, never reused
			name = "Haunted Moon",
			startsAt = 0, endsAt = 0, -- unix seconds UTC; 0 and 0 = not scheduled
			lighting = { -- applied by the server at start, the previous values restored at end
				ClockTime = 0, Brightness = 1.2,
				Ambient = "#463C78", OutdoorAmbient = "#5A5096", ColorShift_Top = "#9B6BFF",
				atmosphere = { Density = 0.35, Color = "#5B2A86", Decay = "#1A0826", Glare = 0, Haze = 1.5 },
			},
			music = { id = 0, volume = 0.4 }, -- approved Creator Store id; obeys the music setting
			wisps = {
				spawnTag = "WispSpawn", -- CollectionService tag on plaza parts
				spawnEverySeconds = 12, maxAlive = 6, lifetimeSeconds = 60, pickupRange = 6,
				odds = { -- weights sum to 1; the event panel reads this same table
					{ kind = "Faint", weight = 0.75, shards = 1 },
					{ kind = "Bright", weight = 0.20, shards = 3 },
					{ kind = "Haunted", weight = 0.05, shards = 10 },
				},
			},
			raidShards = { escape = 5, revengeEscape = 8 },
			shop = {
				{ id = "moon_egg", kind = "egg", price = 60,
				  mutationOdds = {
					{ mutation = "None", weight = 0.50 }, { mutation = "Shiny", weight = 0.30 },
					{ mutation = "Moonlit", weight = 0.13 }, { mutation = "Haunted", weight = 0.06 },
					{ mutation = "Golden", weight = 0.01 },
				  } },
				{ id = "midnight_mew", kind = "critter", speciesId = "midnight_mew", price = 400,
				  limitPerEvent = 1 },
			},
		},
	},
},
```
- **Profile (optional fields, defaults, no migration):**
  - `moonShards: number?`, the wallet, default 0;
  - `eventBuys: { [string]: number }?`, keyed `"<eventId>/<itemId>"`, purchase counts;
  - `eventShardsToday: { day: number, amount: number }?`, for the daily cap.
- **Pure module `src/Shared/Events.luau`:**
  - `activeEvent(config, now)`: at most one, and a bad window counts as off;
  - `rollWisp(odds, roll)`;
  - `rollMutation(odds, roll)`;
  - `canBuy(profile, event, itemId, now)`;
  - `buy(profile, event, itemId, now, rolls)`;
  - `grantShards(profile, amount, now, cap)`.
  These take `now` and the rolls as arguments, with Lune specs: odds sum to 1, limits, cap, NaN
  and negative input, never a negative balance.
- **Server, `EventService`:**
  - the clock and the Lighting and music swap;
  - wisp spawns and server-side pickup (no remote);
  - shards on escape, through the existing escape hook, after escrow credits;
  - the shop;
  - economy events with currency "MoonShards".
- **Remotes in `Net.luau`:** `GetEventState`, `BuyEventItem(itemId)` and the push
  `EventChanged`, each with a limit. The client sends only the item id.
- **Client:** an event panel with the end time, shard balance, both odds tables and the shop.
  It must work at phone size and keep the bottom corners and the top left clear.
- **Contracts:** Types, Net and Config keys change, so `docs/contracts.md` is updated in the same
  commit and gets a reviewer pass.
- **Analytics:** add these events to `design/ANALYTICS.md` (designer follow-up):
  `event_wisp_collected`, `event_item_bought`, `event_started_seen`.

## Screens
Den HUD (phone, plus a PC hotbar: 1 Eggs, 2 Raid, 3 Shop, 4 Critters, 5 Defenses, Q Lockdown),
egg and odds panel, hatch popup, shop, bag, den management, raid portal, raid HUD, outcome cards,
raid log, revenge sheet, notification opt-in card, settings, onboarding hints, rebirth button
and confirm card (F25). After launch: the
event panel (F23) and the starter-pack button. One theme module: `src/Client/Ui/Theme.luau`.
None has been captured at phone size yet. How every screen looks: "UI visual style (F24)" below.

## UI visual style (F24)
Written 2026-11-30 after the owner's feedback: "it doesn't look good or like the viral Roblox
games". Every line here is **proposed**; the producer may settle it and the owner may overturn
it. It replaces the look from D-071 (the owner's design canvas, 2026-10-29) but keeps D-071's
structure: one theme module, a visual and layout pass only, no behaviour changes.

### What is wrong today (from `evidence/F02-ui-touch-*.jpg`, `F02-r2-*.jpg`, `F02-02-*.jpg`)
- Panels are the same dark navy as the night world, so the UI sinks into the background.
- Buttons are flat pastel blocks with dark text and no icon. The genre uses saturated fills, a thick
  black outline, a darker lip underneath for depth, and white text with a dark stroke.
- No text has a stroke. Captions are 10 to 12 px (the odds chip, the den storage line).
- The Glow counter is a large panel in the top left, which CLAUDE.md asks to keep clear.
- The hatch reveal is a grey circle and a sentence. The first steal is two plain banners. Neither
  feels like a reward.
- Six text buttons in a 2×3 grid with no hierarchy. "Options" uses a slot that belongs to a
  core verb.

### The target look in plain words
Bright toy buttons on a dark night. Every button is a chunky rounded candy shape in one saturated
colour, lighter at the top, with a thick near-black outline and a darker lip underneath, so it
looks pressable. Every word is white with a dark outline, in a fat rounded font. Panels are royal
violet, lighter than the world, with a coloured title ribbon and a red X. Icons are big, simple and
filled, with one short word under them. Numbers are huge and count up. Rewards land with a
pop, a burst and a sound. The world stays dark navy, so the UI is the brightest thing on screen
after the critters.

| Reference | What we take | What we leave |
|---|---|---|
| **Steal a Brainrot** (genre reference) | A short vertical stack of square icon-over-label buttons in the middle of the left edge (Shop, Rebirth, Index); cash readout under it, above the thumbstick; round utility icons in the top bar; floating labels over each item with its name, rarity and income per second | Its fonts: a font database lists Comic Sans, Source Sans and Montserrat, which is a meme look and not ours |
| **Pet Simulator 99** | A two-column grid of icon buttons mid-left, currencies directly under it; a red count badge only when something is claimable; snappy button motion; a bigger hatch moment for rarer results | The volume of buttons and offers |
| **Grow a Garden** | Restraint: few, big buttons; a shop window with a clear title header and item rows, each with a green price button; round utility icons in the top bar | Its wood-and-garden palette |

Plus the "cartoony" build recipe from the playbook's Develuper source (note 24): a saturated
gradient with the brightest colour at the top, a darker copy offset down for depth, a black stroke
on the outside, Fredoka One with a thick stroke, and a green price button. No designer teardown of
any of these games exists; the observations come from third-party screenshots and guides
(sources at the end of this section).

### Tokens for `Theme.luau`
Keep the existing function names (`Theme.button`, `panel`, `chip`, `text`, `bodyText`, `bar`,
`orb`, `scrim`, `feedback`) so every screen picks up the new look, and add the new ones named
below. `H` is the height of the safe area (viewport minus `GuiService.TopbarInset`; 355 px at
801×413) and `W` its width.

**Fonts** (Roblox built-in families only; Gotham is deprecated by Roblox, so not GothamBlack):

| Token | Font | Use |
|---|---|---|
| `Theme.font.display` | `Font.new("rbxasset://fonts/families/FredokaOne.json")` (`Enum.Font.FredokaOne`) | Titles, numbers, button labels, icon labels |
| `Theme.font.reward` | `Font.new("rbxasset://fonts/families/LuckiestGuy.json")` (`Enum.Font.LuckiestGuy`) | Reward headlines only: hatch name and rarity word, FIRST STEAL!, ESCAPED!, CAUGHT! |
| `Theme.font.body` | `Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)` (`Enum.Font.BuilderSansExtraBold`) | Body lines, odds species lists, raid log details |

**Text styles.** All text is `TextScaled` inside a box sized in Scale, capped by
`UITextSizeConstraint`. `Theme.MIN_TEXT` becomes **14** (was 10). Text strokes are a `UIStroke`
parented to the label (`ApplyStrokeMode.Contextual`), colour `outline`, `LineJoinMode.Bevel` (note
24), `StrokeSizingMode.FixedSize`. Fixed, not ScaledSize, because buttons scale with `UIScale` on
press and a DevForum bug report says ScaledSize text strokes misbehave under `UIScale`.

| Style | Font | Box height | Max px | Min px | Stroke px | At 801×413 |
|---|---|---|---|---|---|---|
| `hero` | reward | 0.14 H | 56 | 32 | 4 | about 48 |
| `title` | display | 0.09 H | 32 | 22 | 3 | about 30 |
| `number` | display | 0.08 H | 36 | 22 | 3 | about 28 |
| `button` | display | 0.07 H | 24 | 16 | 2.5 | about 24 |
| `iconLabel` | display | 0.30 of its button | 18 | 14 | 2 | about 18 |
| `body` | body | 0.055 H per line | 18 | 14 | 0 on panels, 1.5 over the world | about 18 |
| `caption` | body | 0.045 H per line | 15 | 14 | 0 on panels, 1.5 over the world | 15 |

Text colour is white `#FFFFFF` unless stated. Highlighted words in hints are gold `#FFD84D`
(RichText). A price the player can't afford is red `#FF5A5A`, still stroked.

**Colours** (hex). Fills are a `UIGradient` at `Rotation = 90` from Top to Bottom; Lip is the
darker block under the face.

| Token | Top | Bottom | Lip | Used for |
|---|---|---|---|---|
| `go` (primary) | `#7CF27A` | `#2FC152` | `#1A7F36` | The thing to tap: Buy, Collect, Hatch, Claim, Nice!, every price button |
| `info` (secondary) | `#6FD0FF` | `#2B8CF0` | `#1A55A8` | Navigation: Critters, Den, tabs, Got it |
| `raid` | `#FFB547` | `#FF6A1F` | `#B53D0C` | The steal verb: Raid, Revenge, raid portal |
| `danger` | `#FF7A7A` | `#E5323F` | `#9A1424` | Close X, breach banner, can't-afford, count badges |
| `gold` | `#FFE873` | `#FFB31F` | `#B87608` | Eggs, hint banner border, FIRST STEAL ribbon |
| `lock` | `#C59BFF` | `#7E45F0` | `#4E22A6` | Lockdown, shields |
| `neutral` | `#B9BCD0` | `#7F84A3` | `#4F536E` | Disabled (text stays white with stroke; no half transparency) |
| `panel` | `#4B37A6` | `#2C1F6E` | n/a | Panel body |
| `panelInset` | `#5A46BE` | `#4936A6` | n/a | Rows and cards inside panels |
| `panelSunken` | `#1C1350` | `#1C1350` | n/a | Wells: bars, list backgrounds, the odds chip |
| `glow` (currency) | `#7DF9FF` | `#1FC2F0` | `#0E7FA8` | Glow orb, "+Glow" pops (text `#8AF7FF`) |
| `shard` (event) | `#FF9BF2` | `#D94BD0` | `#8E2A8A` | Event currency (F23) |
| `outline` | `#140A26` | | | Every UIStroke on borders and text |
| `shadow` | `#000000` at 0.55 transparency | | | Drop shadows |
| `scrim` | `#070A1A` at 0.4 transparency | | | Behind popups |

Rarity tiers (chip and card fills, top to bottom; the tier word is always written, never colour
alone):

| Tier | Top | Bottom |
|---|---|---|
| Common | `#E3E7F0` | `#A9B0C4` |
| Uncommon | `#7CF08A` | `#2DBE4E` |
| Rare | `#6CC8FF` | `#2286F0` |
| Epic | `#D08CFF` | `#9140F0` |
| Legendary | `#FFE36B` | `#FFAA14` |
| Mythic | `#FF8CC6` | `#F0307E` |
| Secret | rainbow `#FF5C7A`, `#FFD84D`, `#5CF2A0`, `#5CC8FF`, `#C77DFF` at 0, 0.25, 0.5, 0.75, 1 | slowly rotating (static under Reduce Motion) |

**Shape and depth.**

| Token | Value |
|---|---|
| Corner radius (UICorner in Scale, a share of the shorter side) | Buttons 0.22; icon buttons 0.26; cards 0.12; chips and pills 0.5; panels `UDim.new(0, 20)` at PC, `UDim.new(0, 16)` at phone |
| Border UIStroke (`ApplyStrokeMode.Border`, colour `outline`) | Phone (safe short side 450 px or less): buttons 3 px, chips 2, cards 2.5, panels 4. PC: buttons 4, chips 2.5, cards 3, panels 5. One `Theme.strokePx(kind)` reads the viewport and updates on resize |
| Button lip | The button is a transparent `TextButton` holding a Lip frame (full size, Lip colour, outline, corner) and a Face frame on top, inset by the lip height at the bottom. Lip height 0.1 of the button height, 3 to 6 px |
| Shine | A white frame over the top 45% of the face, `UIGradient` transparency 0.65 at the top to 1 at the bottom |
| Drop shadow | Panels and the HUD groups (stack, counter, action column) only: a `shadow` frame behind, same corner, offset down by 0.025 of its height (at least 4 px), no blur |
| Gradient | Every fill uses its Top and Bottom tokens; `Theme.gradient(parent, token)` replaces the old lighten-by-amount helper |
| Tap targets | 44 px minimum, unchanged |

### HUD elements
| Element | Look | Size and place |
|---|---|---|
| **Left menu stack** | Square icon buttons: icon in the upper 60%, a one-word `iconLabel` that straddles the bottom edge (label box 1.15× the button width, so "Critters" and "Raid Log" fit at 14 px or more). Buttons: **Raid** (`raid`, mask icon), **Shop** (`go`, storefront), **Critters** (`info`, paw; was "Bag"), **Den** (`info`, house), **Raid Log** (`danger`, scroll, with a red count badge for unseen raids). **Options leaves the stack** and becomes a round gear in the top bar strip (a ScreenGui with `ScreenInsets = TopbarSafeInsets`, anchored right), as Steal a Brainrot and Grow a Garden do | Button 0.17 H square (56 to 84 px), gap 0.02 H. Phone: two columns, Raid spans both columns as the featured verb, then Shop and Critters, then Den and Raid Log (3 rows). PC: one column, vertically centred |
| **Glow counter** | A pill directly under the stack (note 24). The Glow orb overlaps its left end at 1.25× the pill height; the number in `number` style, white with stroke; the rate "+3/s" in `iconLabel` style, glow cyan, right-aligned. The event's Shard counter, when on, is a second pill under it in `shard` | Width = stack width (at least 140 px), height 0.11 H (38 to 56 px), gap 0.02 H. The top left is now empty |
| **Den storage** | Leaves the HUD panel. The Collect button carries a thin fill bar along its bottom edge for storage; when storage is full the button turns `gold` and its sub-label reads "Full". The exact numbers move to the Den panel | |
| **Action buttons** (right column) | Wide chunky buttons: icon on the left, `button` label with a smaller sub-label (price with a small Glow orb, or the amount). Lockdown `lock` (padlock), Buy Egg `gold` (egg), Collect `go` (jar). The odds chip above Buy Egg is a `panelSunken` well that keeps every tier and percentage visible at 14 px or more, each tier letter in its tier colour, with the word "Odds"; tapping it opens the egg panel | 0.22 W wide (150 to 220 px), 0.15 H tall (52 to 72 px); positions stay with `HudLayout`, relative to the jump button |
| **Hint banner** | A `panelSunken` pill with a 3 px `gold` border, white stroked `body` text with the key words in gold, and a small drawn arrow on the left that bobs | Top centre, height 0.12 H (at least 40 px), at most 0.5 W, one line where possible and two at most. With the Glow panel gone from the top left, `HudLayout.topBand` centres on the screen; its spec changes with it |
| **World labels** over critters | Name in `display` white with a 2 px stroke, the tier word in its tier colour, "+3/s" in glow cyan. Restyle only; stacking and overlap belong to F15 | |

### Panels and popups
Every popup is a panel: `panel` gradient, a 4 or 5 px outline, the drop shadow, a title ribbon in
the screen's accent colour overlapping the top edge (title text white `title` with stroke), and the
close button. One popup at a time; `scrim` behind.

- **Size:** 0.64 W by 0.88 H at phone (at most 760 by 640 px at PC), centred with AnchorPoint
  (0.5, 0.5).
- **Close button:** top right, overlapping the corner by 30%. A square `danger` button, 0.12 H (44
  to 56 px), with a white X drawn from two bars at ±45°. Every big yellow "Close" button goes.
- **Rows and cards:** `panelInset` with a 2 px outline and radius 0.12. Lists scroll inside a
  `panelSunken` well.

| Screen | Accent | Notes |
|---|---|---|
| Egg and odds panel | `gold` | A drawn egg at the top. One row per tier: tier chip, "1-3 Glow/s", the percentage in `number` style right-aligned, species line in `caption`. A full-width `go` Buy button with price and orb. The odds stay visible above the button before every roll |
| Hatch popup | tier colour | The reveal below |
| Shop | `go` | Pill tabs (Glow items, Robux). Featured item first and bigger (note 24). Every price is a `go` button; Robux prices say "Robux" in words unless an approved Robux icon exists. No urgency wording |
| Critters (bag) | `info` | Grid of cards: a tier-coloured top band, a disc in the critter's glow colour with a tier ring (until F20 models land), name, "+X/s", tier chip |
| Den management | `info` | Pads, upgrades and the storage numbers that left the HUD. Upgrade prices are `go` buttons |
| Raid portal | `raid` | Den cards with the owner's display name, power and a `raid` button |
| Raid HUD | `raid` | Timer and carried-critter pill in top-centre pills, `panelSunken` with a `raid` border |
| Outcome cards | `go` / `info` | ESCAPED! on a `go` ribbon, or CAUGHT! on an `info` ribbon (cheeky, never sad), in `hero` |
| Raid log | `raid` | Rows: the raider's avatar headshot (Roblox's runtime thumbnail, not an uploaded asset), display name, lost critter with its tier chip, time ago, a big `raid` Revenge button, a small `neutral` flag button for report. Unseen rows get a red "New" pill |
| Revenge sheet | `raid` | |
| Notification opt-in card | `info` | Neutral wording, unchanged |
| Settings | `neutral` | Opened from the top-bar gear |
| Onboarding hints | `gold` | The hint banner above; the free-egg card gets a `gold` ribbon "Free Egg", a drawn egg, the line "Odds: Common 100%", and a `go` Hatch! button |
| Event panel (F23), starter-pack button | `shard`, `gold` | Built with these tokens when their features land |

**Toasts:** a pill at top centre under the hint, a drawn icon on the left, white `body` text, a 3 px
border in `go` (success), `info` (news) or `danger` (refused or can't afford). At most two on
screen; each stays 2.5 s.

**Breach banner** (den being raided): a `danger` ribbon at top centre, alarm icon, white `button`
text. It pulses twice, then stays still.

### Reward moments
**Hatch reveal** (note 26's five steps; the server has already rolled, the client only plays it
back; tapping anywhere skips to the end state):
1. The scrim fades in; the drawn egg wobbles (±8°, 0.12 s per swing) for 0.6 s (Common and
   Uncommon), 0.9 s (Rare and Epic) or 1.3 s (Legendary and up). In the last swing the egg's shine
   takes the tier colour.
2. One white disc flash expands from the egg and fades in 0.25 s.
3. The critter pops in at 0.6 → 1.1 → 1.0 scale (Back Out, 0.35 s), shown in a ViewportFrame of
   its current model (the placeholder today, the F20 model later). Behind it, rays built from 8 thin
   tier-coloured bars rotate slowly for Legendary and up; a burst of 12 to 24 sparkle pieces for
   Rare and up.
4. The name in `hero` (reward font), a tier ribbon with the tier word, a "+20 Glow/s" chip with the
   orb, and the odds line in `caption`: "Night Egg: Rare 12%".
5. After 0.4 s a `go` "Nice!" button appears.

**First steal** (when the tutorial critter reaches home):
- A full-width `gold` ribbon with "FIRST STEAL!" in `hero` slams in from 1.4 → 1.0 scale (Back
  Out, 0.3 s), with a 24-piece burst in orange and gold. The escape jingle plays.
- Under it, the stolen critter's card slides up: "Dusk Mouse is in your den" and "+X Glow/s",
  then the HUD rate counts up to its new value.
- After 2.5 s it shrinks away and the existing raid-log tip follows. Later steals get the small
  version: a `raid` toast reading "Stolen! Crumb Rat is in your den".

**Glow gained:** the counter counts up, pops, and a "+141" in glow cyan rises from the Collect
button while 3 to 6 small orbs fly from it to the counter's orb.

### Motion
One helper owns all of it: `Theme.reducedMotion()` reads `GuiService.ReducedMotionEnabled` and
listens with `GetPropertyChangedSignal`. `Theme.tween(instance, info, goal)` applies the goal
instantly when it's on. Easing is TweenService with Back or Quad. Styling Transitions (full release
July 2026) could do hover and press without code, but these screens are built in code, and Roblox
says TweenService is not deprecated.

| Motion | Normal | Reduce Motion on |
|---|---|---|
| Press | The face drops onto the lip; UIScale 0.94; 0.06 s Quad Out; click sound | The face drops instantly, no scale |
| Release | UIScale back to 1, 0.14 s Back Out | Instant |
| Hover (mouse only) | UIScale 1.05, 0.1 s Quad Out; face brightens about 8%; the outline stays dark | Brightening only |
| Panel open | UIScale 0.8 → 1, 0.22 s Back Out; scrim fades in over 0.15 s | Appears instantly |
| Panel close | UIScale 1 → 0.85, 0.1 s Quad In, then hidden | Hidden instantly |
| Toast in and out | Slides down 0.04 H while appearing, 0.18 s Quad Out; out in 0.15 s | Appears and disappears |
| Number count-up | Tween a NumberValue over 0.35 s (small changes) to 0.8 s (large), Quad Out, keeping the K and M abbreviations | Jumps to the final value |
| Number pop | Counter UIScale 1 → 1.12 → 1 (0.08 s Quad Out, then 0.14 s Back Out) | None |
| Floating "+amount" | Rises 0.08 H over 0.6 s, fades in the last 0.2 s | A still label beside the counter for 1 s |
| Orbs to counter | 3 to 6 orbs, 0.45 s Quad In, staggered by 0.04 s | None |
| Reward burst | 12 to 24 primitive pieces fly 0.12 to 0.2 H outward and spin over 0.5 s; at most one flash per reveal, never more than 3 flashes a second (note 26) | No pieces, no flash |
| Claimable badge | Bobs ±0.008 H on a 1.2 s Sine loop | Still |
| Can't afford | Button shakes ±4 px three times over 0.24 s; the price turns red; a toast says how much more is needed | Red price and toast only |
| Secret gradient, Legendary rays, hint arrow | Slow rotation or bob | Still |

Loops stop while their element is hidden. Every press and reward also has a sound (F21 fills the
ids), and nothing is told by sound or colour alone.

### Icons
**Needed:** Raid (mask), Shop (storefront), Critters (paw), Den (house), Raid Log (scroll),
Settings (gear), Close (X), Glow orb, Egg, Lockdown (padlock), Collect (jar), Revenge (lightning
bolt), Report (flag), Shard (diamond), Timer (clock), hint arrow, sparkle (bursts).

**Sources the producer can approve itself:**
1. **Built from UI primitives (the default; F24 passes with these alone).** Frames with
   `UICorner`, `UIStroke` and `UIGradient`, some rotated: the orb is a circle with a highlight dot;
   the egg a tall oval with spots; the X two crossed bars; the padlock a rounded body under a ring
   (a circle with a stroke and no fill); the house a square with a rotated square behind it as the
   roof; the paw an oval and four circles; the gear a circle, three crossed bars and a hole; the
   scroll a rounded rectangle with three line bars; the flag a pole and a rectangle; the diamond a
   rotated square. Each is filled in its button's Bottom colour or white, with the `outline` stroke.
   No text characters, emoji or Unicode symbols as icons. `Theme.icon(name, parent)` builds each one.
2. **Roblox's BuilderIcons font**, only if it loads in Studio: Roblox's own monochrome icon font,
   typed by name. Its font path and licence are not documented (a DevForum post and a third-party
   tutorial disagree on the path), so the producer confirms both and adds a row to
   `assets/LEDGER.md` before using it.
3. **Roblox's generators in Studio** (`/generate_mesh`): optional 3D versions of the egg and the
   Glow orb, shown in a ViewportFrame on the egg panel and hatch popup only, not on the HUD. Logged
   in the ledger as usual.

Roblox-published packs (templates, Synty) are 3D world kits, not 2D icons, so none apply here.

**Optional, needs the owner:** a set of painted PNG icons (512 px, saturated, outlined, for
example drawn from Material Symbols or Lucide shapes, which need no credit, or commissioned; note
25 gives 3,500 to 5,000 Robux for a whole UI), uploaded by the owner and marked approved in the
ledger. The same goes for a Robux icon. `Theme.icon` returns the approved image when an id is
filled in and the primitive otherwise, so it is a one-line swap. **F24 never requires it.**

### What stays
- Phone first: everything is sized with Scale and constraints and checked at 801×413 touch, then PC.
- The bottom corners and the top left stay clear. The Glow counter's move under the stack *frees*
  the top left.
- Every roll shows its odds on screen (the HUD chip, the egg panel, the hatch popup's odds line).
- One popup at a time, and the close button always top right.
- No behaviour, price, odds or remote changes. The work is in `src/Client` only: Theme, the HUD
  controllers, `HudLayout` and its spec.
- **F15 comes after F24.** F24 sets the look; F15 then checks layout, sizes, safe zones, gamepad
  and Reduce Motion on the restyled screens, at the sizes in its own done_when.

**Build order inside F24** (note 24's process): tokens and Theme helpers (button with lip, text
stroke, icons, motion) → HUD (stack, counter, action column, hint, toasts), checked at 801×413
before going on → egg panel and hatch popup → shop, critters, raid log → the remaining screens →
the reward moments → after-screenshots. Take the before-screenshots of every screen first: the
existing `F02-*` evidence covers the HUD at 801×413 only.

**Sources for this section** (checked 2026-11-30): the vault's `Sources/Research/UI and Visual
Design.md` and note 24 (HUD screenshots of the reference games); [AllThingsHow on Steal a
Brainrot's left HUD](https://allthings.how/?p=329201); [Fonts In Use: Steal a
Brainrot](https://fontsinuse.com/uses/73361/steal-a-brainrot-video-game); [DevForum: PS99 button
animations](https://devforum.roblox.com/t/how-do-i-get-these-silky-smooth-button-animations/2917473);
[Sportskeeda on PS99's special top-rarity hatch](https://sportskeeda.com/roblox-news/pet-simulator-99-how-hatch-gargantuan-pet-winter-world);
[Font datatype](https://create.roblox.com/docs/reference/engine/datatypes/Font);
[Introducing Builder Font, deprecating Gotham and Arial](https://devforum.roblox.com/t/introducing-builder-font-deprecating-gotham-and-arial/2868222);
[UIStroke improvements beta](https://devforum.roblox.com/t/studio-beta-uistroke-improvements-scaling-offsets-and-more/3958036)
and [ScaledSize under UIScale bug](https://devforum.roblox.com/t/uiscale-scaling-a-text-with-scaled-size-uistroke-bug/4238464);
[UI appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers);
[Styling Transitions](https://devforum.roblox.com/t/full-release-styling-transitions/4646870);
[Accessibility: Reduce Motion](https://create.roblox.com/docs/production/publishing/accessibility);
[BuilderIcons on DevForum](https://devforum.roblox.com/t/robloxs-secret-buildericons-font-and-how-to-use-it/4620737);
the playbook's Develuper note (cartoony button recipe). Third-party "brainrot" and "stud" UI kits
on BuiltByBit show the style is current but are not sources of truth.

## Art and audio
Chunky, toy-like night critters glowing softly in a dark navy moonlit town. Rules:
`docs/style-bible.md`. **Everything in the game today is a placeholder**: greybox dens, critters
drawn as shapes, sound cues with empty IDs. Assets come from the sources in the playbook's note 25
(own low-poly models, Roblox's generators, CC0 libraries, the Creator Store for audio) and are
tracked in `assets/LEDGER.md`. Event lighting is data; event music is one approved Creator Store
track.

## Compliance
- Replays are single clips: no feed, no autoplay, no reward for watching.
- Player text goes through the text filter. Blocked players never match.
- A report button on every raid log entry (today it points to Roblox's menu; a real flow is feature F19).
- Lowest content maturity label: cartoon theft and tagging only. That is why the event is not
  called "Blood Moon".
- Countdowns are real and never restart; no urgent purchase wording (note 23).

## Launch scope
In: everything in `features.json`.

Cut until after launch (**decided by producer, owner may overturn**; one person, about a month,
notes 11 and 90):
- replay viewer and clip export;
- Nemesis;
- crews;
- trading;
- creator codes;
- paid eggs and Glow packs (never, under the monetization rules);
- price tests;
- the raid scout perk, VIP's cosmetic perks, cosmetic passes and accessories;
- the starter pack, event pass and 9-Robux shield;
- the portal's Friends row and the invite button;
- mutations on normal eggs;
- egg tiers by den level (F17's option 4).

Built and kept off at launch: the lockpick and the storage-full notification.

## Targets
Sessions per daily user 2.0+ (the core bet), D1 30%+, D7 12%+, revenge rate 30%+, raid success
45–60%, like ratio 85%+. Compare with the playbook's note 52 before launch.

## For the owner
Flagged because they touch prices, odds or children. Every one can be overturned with one value.
- **Prices:**
  - Every Robux price above is a proposal.
  - VIP's Glow perk is worth about +2–4% of a day's Glow, because most Glow is earned offline and
    VIP counts only online (D-061). Either price VIP as a small perk, or set
    `Purchases.vipBoostsOffline = true`, which makes VIP +50% on everything and moves a VIP
    player's first rebirth about a third earlier.
  - Config holds the event pass at 399; the proposal is 199, cosmetic only.
  - F17 raises Glow prices only (eggs 150 → 400 at level 1, growth 1.32 → 1.26; smoke 2,100,
    decoy 2,400). No Robux price moves.
- **Pace (F17):** note 21 suggests a first rebirth inside the first session; this game puts it at
  weeks 3–4 because it is the day-28 return reason (note 22). To make it sooner, set
  `Economy.rebirthMinTier` to "Epic" (one value).
- **Odds:**
  - Egg odds are unchanged.
  - New tables: Moon Egg mutations (Golden 1%) and wisp kinds. None is ever paid.
  - Mutations are event-only at launch.
- **Children:**
  - The audience includes under-13s.
  - The event is "Haunted Moon", not "Blood Moon".
  - Shards never expire.
  - A Secret bought with about 4 hours of event play can be stolen from a pad. The vault protects
    it and the 3-a-day loss cap applies. Say if bought Secrets should be untouchable instead.
  - F24's reward moments celebrate a cartoon steal ("FIRST STEAL!"). They have at most one flash
    per reveal (never more than 3 a second), honour Reduce Motion, and no button uses urgent
    wording.
- **UI style (F24, all proposed):**
  - It replaces the look of your design canvas (D-071). If you want to keep parts of the canvas,
    say which.
  - Options moves from the left stack to a gear in the top bar, and "Bag" is renamed "Critters".
  - The odds chip changes shape but still shows every tier and percentage. No odds or prices change.
  - Painted icons or a Robux icon would need you to upload images. They are optional; F24 passes
    with icons drawn from shapes.
