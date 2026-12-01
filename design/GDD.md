# Raid Night — game design

The design contract. Only the `designer` and the owner edit this file. Idea score, market
scorecard and weakest points are in the vault: `Games/Raid Night/Design Doc.md`. Tuning numbers
are in `src/Shared/Config.luau`; where a number appears here it is a summary, and Config wins.

Rewritten on 2026-11-30 from `docs/archive/design-summary.md` and the Phase 2 gate report, in the
shape the playbook's designer uses. Lines marked **proposed** are not yet decided by the owner.

## Pitch
A steal-and-collect game where your den earns, and gets raided, while you are offline.

- **Genre:** "Steal a..." / base-raiding collection (playbook note 13, genre 6).
- **Reference game:** Steal a Brainrot (**proposed**; the earlier design said "the proven steal loop").
- **The 20% that differs:** raids happen while the defender is offline, and the raid log and a
  notification name the raider so the defender comes back for revenge.
- **Fantasy:** steal (**proposed**).
- **Unique mechanic:** async raids in a pocket copy of an offline den inside the raider's own
  server, plus a revenge raid that ignores the shield once and pays +10% loot.
- **Hardest system:** moving a critter between two players' saves exactly once (escrow).
- **Audience:** teens and adults on phone and PC (**proposed**). Notifications reach opted-in
  players aged 13+ only, so the in-game raid log must carry the revenge hook for everyone else.

## Core loop
Collect critters → den earns Glow, even offline → raided while away → raid log and notification
→ raid back or raid others → upgrade den and defenses → collect more.

- **Tension:** heavier critters are rarer and slower to carry; the owner can tag a carrier to
  make them drop; lockdown closes the den for 45 seconds; stored Glow is stealable until collected.
- **Rolls (server only, odds on screen):** egg tier, species and mutation (Shiny ×1.5, Moonlit ×2,
  Haunted ×3, Golden ×5).

## First session
Built and timed in Studio at 60 seconds from join to first steal (single client).

| When | What happens |
|---|---|
| 0:00–0:30 | Spawn in your den at night. A free egg hatches straight away |
| 0:30–1:00 | Place the critter, watch Glow tick up, first collect |
| 1:00–1:30 | Buy a second egg with Glow (50 instead of 150, once) |
| 1:30–3:00 | Guided steal from a tutorial den next door; the critter is a one-time untradeable grant |
| 3:00–3:30 | Critter home, celebration, raid log explained in one line |
| After | 30-minute live shield, then 48-hour new-player protection |

The notification opt-in is not asked here; it comes after the first real raid.

**Open against the playbook (note 20):** the first reward should land within 10 seconds. The
free egg is immediate, but nobody has measured the seconds to the hatch on a phone. The
`first-timer` agent measures it (feature F02).

## Progression
- Den level raises pads from 6 to 30. Seven critter tiers, 40 launch critters.
- Traps on a grid; critters can be assigned as guards (guards earn nothing).
- Gear, bought and upgraded with Glow: grapple, smoke bomb, decoy, speed coil, lockpick.
- Vault: critters in it are never stealable in async raids and earn 50%.
- Rebirth pace after eggs reach Mythic is undecided (owner decision, see `BOARD.md`).

## Reasons to return
| When | Reason |
|---|---|
| Day 2 | Storage fills (8-hour cap at den level 1); the raid log on login; revenge |
| Day 7 | A themed night event on the same day each week, with new critters (**not built**) |
| Day 28 | Not designed. **Proposed:** collection completion and one limited Secret critter per event |
| Bring a friend | Not designed. **Proposed:** raid a friend's den from the raid portal |
| Week-two update | The first night event (Blood Moon in the earlier plan, without paid summons) |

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

## Monetization
Protection, convenience, status and social moments. Never ransom. Glow is earn-only. No
Robux-bought randomness at launch. Robux-linked Glow multipliers never apply to players whose
PolicyService info restricts paid random items.

| Product | Type | Price (Robux) | The pain it removes |
|---|---|---|---|
| VIP | pass | 399 | Slow income (1.5× Glow). Other perks undefined |
| Vault slot | pass | 199 | Losing a favourite critter |
| Auto-collect | pass | 149 | Stored Glow stolen before you collect it |
| Raid scout | pass | 249 | Raiding blind. Perk undefined; proposal is +1 target |
| Den theme, gear skin, escape emote | pass | 149 / 99 / 49 | Status |
| Shield | product | 49 | Being raided while away |
| Lantern Night | product | 99–199 | Slow income for the whole server for 15 minutes; buyer announced |
| Timer skips, event pass, accessories | product | undefined | Not built |
| Starter pack | one-time | undefined | **Proposed**: the playbook's template expects one; none is designed |

Product IDs are all 0 in `Config.Purchases` until the owner creates them in the Creator Dashboard.
Prices are the owner's.

## Screens
Den HUD (phone, plus a PC hotbar: 1 Eggs, 2 Raid, 3 Shop, 4 Critters, 5 Defenses, Q Lockdown),
egg and odds panel, hatch popup, shop, bag, den management, raid portal, raid HUD, outcome cards,
raid log, revenge sheet, notification opt-in card, settings, onboarding hints. One theme module:
`src/Client/Ui/Theme.luau`. None has been captured at phone size yet.

## Art and audio
Chunky, toy-like night critters glowing softly in a dark navy moonlit town. Rules:
`docs/style-bible.md`. **Everything in the game today is a placeholder**: greybox dens, critters
drawn as shapes, sound cues with empty IDs. Assets come from the sources in the playbook's note 25
(own low-poly models, Roblox's generators, CC0 libraries, the Creator Store for audio) and are
tracked in `assets/LEDGER.md`.

## Compliance
- Replays are single clips: no feed, no autoplay, no reward for watching.
- Player text goes through the text filter. Blocked players never match.
- A report button on every raid log entry (today it points to Roblox's menu; a real flow is feature F19).
- Lowest content maturity label: cartoon theft and tagging only.

## Launch scope
In: everything in `features.json`.

Cut until after launch (**proposed**, to keep the build small, playbook note 11): replay viewer
and clip export, Nemesis, crews, trading, creator codes, paid eggs and Glow packs, price tests.

## Targets
Sessions per daily user 2.0+ (the core bet), D1 30%+, D7 12%+, revenge rate 30%+, raid success
45–60%, like ratio 85%+. Compare with the playbook's note 52 before launch.
