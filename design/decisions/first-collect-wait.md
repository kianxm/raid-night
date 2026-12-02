# Decision: the wait after the first Collect

Date: 2026-12-01. Decided by the producer from the playbook while the owner is away
(**proposed; owner may overturn**). Config values only, one line to revert.

## The problem
After the first Collect, the onboarding egg costs `Config.Onboarding.buyEggPrice = 50` Glow. The
Collect hint appears once the jar holds `OnboardingMath.COLLECT_MIN_STORED = 10`
(`src/Client/Hud/OnboardingMath.luau`), so a player who follows the hint banks about 10 Glow and
then waits for the other 40 with nothing to do:

| Starter Common | Commons at this rate | Idle after a guided first Collect (price 50) |
|---|---|---|
| 1 Glow/s | 3 of 10 | about 40 s |
| 2 Glow/s | 4 of 10 | about 20 s |
| 3 Glow/s | 3 of 10 | about 13 s |
| Mean over the free egg's even species roll | | about 24 s |

Measured: `evidence/F02-r3.md` (finding 1, about 40 s at +1/s), `evidence/F02-r2-pc.md` (banked 14,
waited about 40 s), `evidence/F03-03-06.md` "Idle time after first Collect" (25 to 50 s).

## The choice
**`Config.Onboarding.buyEggPrice`: 50 -> 10.** No other key changes.

Why 10: it equals the jar level at which the Collect hint fires, so the guided first Collect banks
the whole price. The player taps Collect, then Buy Egg, with no dead time, for every starter Common.

## What the playbook says
- **20 Core Loop and First Session**: "If your game requires effort before joy, you're bleeding
  retention"; first-play bounce is measured at under 60 seconds and at 1 to 3 minutes, so the first
  minute counts directly; "count the steps a new player takes before their first reward and cut
  them". A 40-second wait sits inside that first-minute window.
- **12 Game Design and Progression**, Onboarding: "Remove friction in the first 90 seconds", and
  the progression section's example: only about 60% bought the first upgrade, "so he made the
  first upgrade cheaper". The onboarding egg is this game's first purchase.
- **21 Economy and Balancing**, pacing hypotheses: "First upgrade under 30 seconds" (synthesis,
  to be tested). Balancing procedure step 5 repeats the cheaper-first-upgrade fix. Rule 5:
  tunables are data in a config, which is what makes this a one-value change.

## Expected timing after the change (proposed, by hand; not yet run in the sim)
- Guided path (Collect when the hint says so): **0 s idle** at every starter rate. Allow up to
  about 1 s at 1 Glow/s if the server's stored value trails the client's prediction and the
  Collect banks 9.
- A player who taps Collect before the hint (jar under 10): at most (10 - banked) / rate, so at
  most about 9 s at 1 Glow/s, 4 s at 2, 3 s at 3. Then the existing "Collect again" / wait hint
  covers it.
- Join to second egg, floor model (hatch about 10 s after join, Collect at 10 Glow, about 5 s to
  tap Collect and Buy): about 25 s at 1 Glow/s, under the note-21 30-second hypothesis. With 50 it
  was about 65 s.
- `tools/sim/onboarding.luau` collects at 30 s in its floor model, so every price at or below 20
  shows the same floor row; its `PRICES` list has no 10 or 20 row today. Whoever lands the change
  should add 10 to `PRICES` and paste the output into the evidence.

## What it does to the later economy
- It is one egg per player, ever: the discount applies only while the next onboarding step is
  `buyEgg`, steps only move forward, and old saves read as finished (`Economy.paidEggPrice`).
  The player keeps 40 Glow they would have spent.
- 40 Glow against the first den upgrade (500) is a few seconds sooner at the 3-critter income the
  player has by then (free critter, second egg, tutorial Dusk Mouse). Nothing beyond the first
  five minutes moves.
- `tools/sim/economy.luau` does not read `buyEggPrice`, so the den-level-40 and first-rebirth
  targets in the GDD's F17 table are unchanged by construction.
- Odds are unchanged (same table as any paid egg). Nothing is bought with Robux; Glow is never
  sold. No exploit: the most a player can gain over a normal egg is the price difference, once.

## Why not the other levers
- **Free starting Glow or a first-collect bonus**: no Config key exists. `Profile.new` gives 0
  Glow in code, so either would be a code change, not a value change.
- **Price 0**: removes the "spend Glow" lesson and makes the `buyEgg` funnel step meaningless
  (note 12: one funnel step per milestone purchase); `OnboardingEgg.spec` also uses
  `DISCOUNT - 1`.
- **Price 20**: still about 10 s idle at 1 Glow/s, and join-to-egg is about 35 s, over the
  note-21 hypothesis.
- **Faster starter critters**: changes the Common Glow/s ranges, the catalog and every later
  number. Not a first-session fix.

## Coupling to watch
The zero-wait result depends on `COLLECT_MIN_STORED = 10` (a client constant). If that constant is
raised, the price stays affordable on the first Collect; if it is lowered below 10, a short wait
returns. Keep the two equal, or keep the price at or below the hint threshold.

## Files to update in the same commit (not done here; designer does not touch `src/`)
- `src/Shared/Config.luau` line 194: `buyEggPrice = 10`, and the comment above it (line 193) that
  cites "about 1:05".
- `docs/contracts.md` line 996: default `50` -> `10` (CLAUDE.md: contract changes ship with the
  Config change; value-only, so a short `reviewer` pass).
- `design/GDD.md` lines 52, 131 and 171 ("50 instead of 400", "The onboarding egg is 50", "the
  50-Glow egg at about 1:05").
- `DECISIONS.md`: one line pointing here.
- Re-run `lune run tests/run.luau OnboardingEgg` (asserts only whole, non-negative, below the
  normal price; 10 passes) and one first-timer run timing Collect -> Buy Egg.

## To revert
Set `Config.Onboarding.buyEggPrice` back to `50`. No data migration: the price is read at purchase
time and nothing about it is saved.

## For the owner
No Robux price, no odds and nothing child-specific changes. The only effect is that a new player's
second egg costs 10 Glow instead of 50, once.
