# Decision: the Bag as raid-proof storage

Date: 2026-12-01. Recommended by the designer for the producer to decide while the owner is away
(**proposed; owner may overturn**). Answers `review/05.md` should-fix 2.

## The problem
Critters in the Bag (`placement = "Inventory"`) earn 0 Glow (GDD multipliers: "guard and bag 0")
and can't be stolen, because `Escrow.debitDefender` only takes a critter whose placement is `Pad`
(`src/Shared/Escrow.luau:231`). A player with more critters than usable pads can swap a lower
critter onto a pad and push a favourite into the Bag (`Economy.place`, `src/Shared/Economy.luau:731-733`).
`autoPlace` only fills empty pads, so the favourite stays there. The Bag has no cap, so it looks
like a way around the Vault limit (1 slot + 1 per rebirth) and the Vault-slot pass (199, proposed).

## The pick: (a) accept it. No code or Config change
Hiding in the Bag is a real trade, not a free one:

| Where a favourite sits | Earns | Stealable in raids |
|---|---|---|
| Pad | 100% | Yes (1 critter per async raid, 3 a day at most, shields and protection apply) |
| Vault | 50% (`Config` `vaultMultiplier = 0.5`) | No |
| Bag | 0% | No |

Example: the Midnight Mew is 12,000 Glow/s on a pad. In the Vault it still earns 6,000/s; in the
Bag it earns nothing. So the Vault, and a Vault slot bought with the pass, always beats the Bag for
the same protection. The pass still removes a real pain.

## Why (playbook)
- **21 Economy and Balancing**, sources and sinks: the Bag creates no Glow and moves none, so the
  hiding trick can't inflate anything. It only gives up income. Rule 5 (tunables as data) is not
  needed, because there is nothing to tune.
- **23 Monetization**, principle 2 ("sell the fix for a pain players already feel") and principle
  3 ("convenience, not raw power"): the pass's pain becomes "choosing between a favourite's income
  and its safety". The Bag can't remove that pain, because the Bag removes the income. Taking Bag
  critters in raids to push pass sales would sell protection from a loss the game just made
  harsher, which comes close to the ransom that the GDD's Monetization section rules out.
- **13 Genre Blueprints**, section 6 ("Steal a..."): income comes from "placed" units, and you
  steal from bases. What a raider can take is what stands in the den and earns. An unplaced critter
  being out of reach fits the genre and is simple for a 10-year-old: "on a pad it earns and can be
  stolen; in the Vault it is safe and earns half; in the Bag it is safe and earns nothing."

## Why not the others
- **(b) Raids take Bag critters.** It breaks the brief's child-safety constraint. The Bag fills on
  its own (overflow after every egg once the pads are full, and lost pads after rebirth), so new
  players would lose critters they never chose to expose. Raiders can't see Bag critters either:
  the pocket den lays out pad critters by `padIndex` (`Net.luau:77`), and a live carry needs a
  critter standing in the den. That means new code in Escrow, RaidRules and the pocket layout, not
  a flag.
- **(c) Refuse moves into the Bag when the Vault is full.** Every swap of a Bag critter onto an
  occupied pad sends the pad's critter to the Bag (`Economy.luau:731-733`). With 1 Vault slot,
  usually full from the first hours, this would block the main way to upgrade a full den (putting
  a new hatch on a pad). A 10-year-old would see "Can't move it now" with no clear reason.
- **(d) Pads always hold your best critters** (auto-sort the Bag to the weakest). This removes the
  trick, but it overrides the player's own moves: "I moved it and it moved back", the same kind of
  lying UI that D-057 just removed. It is also a code change to `autoPlace`.

## What changes
- `src/`: **none.** `Config.luau`: **none.**
- Docs (producer or designer, same commit as the DECISIONS line):
  - `design/GDD.md` Progression, after "Vault: critters in it are never stealable in async raids
    and earn 50%.", add: "Bag: unplaced critters earn nothing and can't be stolen."
  - `design/GDD.md` Monetization table, the Vault slot row's pain: "Losing a favourite critter"
    becomes "Choosing between a favourite's income and its safety".
  - `DECISIONS.md`: one line pointing here.
- UI rule for later screen work (F15): never label the Bag "safe" or suggest hiding critters
  there. Bag cards keep showing "Not placed" and 0 income, which is honest without advertising the
  trick.
- Optional: a Lune spec pinning the accepted rule (an async debit with `critterUid` on an
  `Inventory` critter takes Glow only), so a later change can't flip it silently.

## To revert
Nothing was changed, so there is nothing to undo. If playtests or post-launch data show players
parking top critters in the Bag at scale (a high share of dens with a Legendary or better in the
Bag while weaker critters sit on pads), revisit (d) behind a Config flag defaulting off. No data
migration either way: `placement` is unchanged.

## For the owner
- **Price:** the Vault-slot pass (199, proposed) is pitched as "keep a favourite safe *and*
  earning". Check that you are happy with that pitch, since the free Bag already gives "safe, not
  earning".
- **Odds:** none involved.
- **Children:** nothing new can be lost. The decision keeps auto-overflowed Bag critters out of
  raids, so a new player never loses a critter they didn't place.
