# Decision: economy pace after Mythic eggs (F17)

Date: 2026-12-01. Decided by the producer (designer) from the playbook while the owner is away
(**decided by producer, owner may overturn**). Config values only, four lines to revert. Confirms
and details the 2026-11-30 line in `DECISIONS.md` (F17, option 1).

## The problem
Phase 2 raised `Economy.eggMaxTier` from Uncommon to Mythic (D-003, P2.4). That made each egg worth
about 7 times more (note 21: sum value x chance):

| Egg cap | Expected Glow/s of one egg | Per 100 Glow at den level 1 (price 150) |
|---|---|---|
| Uncommon (Phase 0-1) | (0.55 x 2.0 + 0.25 x 7.8) / 0.80 = 3.8 | 2.5 |
| Mythic (now) | 1.1 + 1.9 + 3.5 + 6.9 + 8.8 + 4.4 = 26.6 | 17.7 |

Tier means from `src/Shared/Data/Critters.luau`: Common 2.0, Uncommon 7.8, Rare 29, Epic 115,
Legendary 488, Mythic 2,200. Legendary and Mythic are only 2% of eggs but half of the expected
value. Result in the Phase 2 sim: den level 40 on day 2.7 (was 16.7), then about 19 days with
nothing new before the first rebirth on day 21.7.

## The four options (`docs/archive/gate-report-phase2.md`, issue #138)
| # | Option | Sim result (#138) | Verdict |
|---|---|---|---|
| 1 | Egg price 400 x 1.26^(level - 1) (was 150 x 1.32^(level - 1)) | L40 day 4.7, first rebirth day 23.8, Glow held about 15 egg prices | **Chosen** |
| 2 | Double Legendary and Mythic odds | Faster, not slower (expected value per egg rises to about 39 Glow/s) | Rejected |
| 3 | No change | L40 day 2.7, rebirth day 21.7 | Rejected |
| 4 | Egg tiers unlock by den level | Would hit both targets | Rejected for now |

## The choice
Option 1, plus one small variant: two gear prices move so that every gear item still costs at
least 2 eggs at den level 5 (the level where a den can first be raided). Without it, the smoke bomb
falls from 3.3 eggs to 1.5 eggs.

| Config key | Old | New |
|---|---|---|
| `Economy.eggPriceBase` | 150 | **400** |
| `Economy.eggPriceGrowth` | 1.32 | **1.26** |
| `Gear.items.smoke.price` | 1500 | **2100** |
| `Gear.items.decoy.price` | 2000 | **2400** |

Unchanged on purpose: `Economy.upgradeCostBase` 500, `upgradeCostGrowth` 1.35, `maxDenLevel` 50,
`rebirthMinTier` "Legendary", `eggMaxTier` "Mythic", every `EggOdds` weight,
`Onboarding.buyEggPrice` 10 (`first-collect-wait.md`; 10 is still below the normal price, so the
discount still applies), grapple 2500, speed coil 3000, lockpick 5000.

Prices that result: egg 400 at level 1, 1,008 at level 5, 3,201 at level 10, 3.28M at level 40,
33.1M at level 50. The two curves cross at about level 22: eggs cost more than before below it and
less above it. That slows the first days most and keeps the Legendary hunt at level 50 affordable.

## Why (playbook note 21, with notes 22 and 90)
- **Tune through Config, not code.** Note 21, rule 5: "Every tunable number is data, not code."
  Fix 3 of "Detecting and fixing inflation" is a Config change "behind a flag you can revert".
  Option 1 is four values. Option 4 needs new logic, new keys, a contract change and odds that
  change by level (note 21's disclosure section: displayed odds must follow every modifier). It
  stays the lever for after launch if the funnels show a wall (GDD "Launch scope").
- **Don't hand out the best items more often.** Note 21 cites a developer who believes "handing
  out the best items too often" damaged his economy. Option 2 does exactly that, makes the pace
  problem worse, and changes the published odds players already see.
- **Write target times first, then check them.** Note 21's balancing procedure, steps 1-2: a
  small simulator and target times for each milestone. The targets are below and the sim must
  print them (next section).
- **Watch the wallet.** Note 21's inflation signals include "a currency earned but not spent" and
  a rising average wallet. #138 measured Glow held at about 15 egg prices under option 1. The sim
  keeps printing held / egg price so the playtester can see that it is not climbing.
- **Rebirth can still be tuned live.** Note 21: "If the first rebirth feels late, lower the
  unlock tier." Here that is `Economy.rebirthMinTier` "Legendary" to "Epic", one value.
- **Progression over weeks.** Note 22: "Progression that takes weeks: upgrades, rebirths,
  collection indexes", and days 2-7 and 8-28 are read separately. Option 1 puts den level 40 in
  the first window and the first rebirth late in the second. Option 3 empties days 3-21. Note 90
  lists a game that is finished too fast as a launch mistake.

**Where this departs from note 21.** Note 21's pacing hypotheses put the first rebirth inside the
first session (20-30 minutes). That hypothesis is synthesis, written for idle ladders with no PvP.
Here a rebirth resets the den other players raid, and the day-28 return reason in the GDD is the
first rebirth, so it is set at weeks (note 22). The first-session hypotheses that still apply are
met: first purchase (the 10-Glow egg) at about 0:35, first den upgrade at about 3.5 minutes. Flagged
for the owner below.

## Target times the sim must show
Median sim player: 2-3 sessions a day of 10-25 minutes, about 44 minutes of play a day
(`tools/sim/economy.luau` SIM table). "Day" is the sim's own measure: days since the UTC
midnight before the first session.

| Milestone | Target (median) | Accept | Hours played (target) |
|---|---|---|---|
| Den level 40 | day 4.7 | day 4.0-6.0 | about 3.4 h (accept 2.9-4.4 h) |
| First rebirth eligible: den level 50 and at least one Legendary-or-better critter (F25's rule, `Economy.canRebirth`) | day 23.8 | day 20-27; at least 90% of sim players (54 of 60) within 120 days; 0 players stuck at level 50 without a Legendary | about 17.4 h (accept 14.6-19.7 h) |

The day targets are #138's measurements. The hours are the days times 43.75 minutes (the sim's
mean of 2.5 sessions x 17.5 minutes); the sim's own "hours played" replaces them. The full ladder,
in minutes of play, is in `design/GDD.md`, "Play-time ladder".

## What `tools/sim/economy.luau` must print (scripter, F17 step 2)
1. **Scenarios.** `current` uses Config as it is (with the four new values). Replace the stale
   `PROPOSED` table (it holds 500 / 1.32 / 150, which are the pre-F17 values) with
   `BEFORE_F17 = { ["Economy.eggPriceBase"] = 150, ["Economy.eggPriceGrowth"] = 1.32 }` and a
   scenario `before-f17` for comparison. Keep `phase1-cap`. Drop `proposed` and `proposed-p1`.
2. **Record** per player `rebirthPlayed = out.played / HOUR` at the same moment `rebirthDay` is
   set (`Economy.canRebirth` first true). `levelAt[40]` already holds `days` and `played`.
3. **Header line** per scenario, so the playtester can check Config without opening it:
   `Config: eggPriceBase 400, eggPriceGrowth 1.26, upgradeCostBase 500, upgradeCostGrowth 1.35, rebirthMinTier Legendary, eggMaxTier Mythic, smoke 2100, decoy 2400`
4. **Pace check block** after each scenario's existing tables. Exact wording, numbers from the
   run, thresholds from a `TARGETS` table at the top of the sim (not Config: they are test
   targets, not tuning):
   ```
   Pace check (targets: design/decisions/economy-pace.md)
   - Den level 40: median day 4.7 (p10 x.x, p90 x.x), median 3.4 h played; 60/60 players reached it. Target day 4.0-6.0: PASS
   - First rebirth eligible (den level 50 + Legendary or better): median day 23.8 (p10 x.x, p90 x.x), median 17.4 h played; 57/60 within 120 days; 0 stuck. Target day 20-27, at least 90% of players, 0 stuck: PASS
   - Glow held / egg price at last session end: day 7 x.x, day 28 x.x (watch, no pass mark)
   ```
   PASS or FAIL is printed for every scenario. Only `current` decides F17.
5. **Evidence.** Paste the full output of `lune run tools/sim/economy.luau` (60 players, every
   scenario) into F17's evidence file. The run is seeded, so a second run must print the same.

## If the run misses the band (scripter may apply this without coming back)
The sim changed after #138 (bag storage, profile fields), so the numbers may drift. Use
`lune run tools/sim/economy.luau 60 custom Economy.eggPriceBase=... Economy.eggPriceGrowth=...`.
1. Den level 40 median before day 4.0: raise `eggPriceBase` by 50 (stop at 600). After day 6.0:
   lower it by 50 (stop at 250).
2. Den level 40 in band but rebirth median outside 20-27, or fewer than 90% rebirth: move
   `eggPriceGrowth` by 0.01 (up if rebirth is early, down if late), within 1.22-1.30.
3. At most four sweep runs. If none hits both bands, keep the closest values, write all runs into
   the evidence and hand back to the producer. Do not change `rebirthMinTier`, `maxDenLevel` or
   odds in this feature.
4. If `eggPriceBase` moves, keep every gear level-1 price at least 2 x `Economy.eggPrice(5)`,
   rounded up to a whole 100. Never lower a gear price below the table above.
5. Write the final values into this file, `design/GDD.md` (sources and sinks, both ladders) and
   `docs/contracts.md` in the same commit.

## Files that change with the Config values (not done here; designer does not touch `src/`)
- `src/Shared/Config.luau`: the four values above.
- `docs/contracts.md` gear table (lines 863-864): smoke 1,500 -> 2,100, decoy 2,000 -> 2,400.
  Values only, no keys change. A short reviewer look is enough.
- `tools/sim/economy.luau`: as above.
- Tests read prices from Config (`Economy.spec`, `GearRules.spec`), so none should need a new
  number. Run all four commands.

## To revert
Set the four keys back to 150, 1.32, 1500 and 2000. No data migration and no saved field: egg and
gear prices are read at purchase time, and saved gear levels do not depend on price. Nothing is
published, so no player has paid a changed price.

## For the owner
- **Prices:** Glow prices only. No Robux price changes.
- **Odds:** unchanged. Option 2 was rejected partly to keep the published odds.
- **Children:** the pace is weeks with no timers or time pressure. A player at level 50 without a
  Legendary keeps buying eggs at the published 2% Legendary-or-better rate; the sim checks that no
  one gets stuck there.
- **Pace:** note 21 suggests a first rebirth in the first session. This game puts it at weeks 3-4
  (note 22). If you want it sooner, the one-value lever is `rebirthMinTier` "Epic".
