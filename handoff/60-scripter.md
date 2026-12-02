# Handoff 60 - scripter - F17 Economy pace after Mythic eggs

## What changed
- `src/Shared/Config.luau`: Economy.eggPriceBase 150->400, eggPriceGrowth 1.32->1.26, Gear smoke price 1500->2100, decoy 2000->2400. Values only. Onboarding.buyEggPrice stays 10.
- `docs/contracts.md`: gear table smoke 2,100, decoy 2,400 (no egg price value was quoted there; formula is by reference only).
- `tools/sim/economy.luau`: TARGETS table; stale PROPOSED removed, BEFORE_F17 + scenario `before-f17`; `proposed`, `proposed-p1` dropped; `phase1-cap` kept; `phase2` kept (now identical to `current`); rebirthPlayed recorded; Config header line; Pace check block with PASS/FAIL per scenario.
- Specs: none changed (no spec asserts the old prices; they read Config).
- Note: `before-f17` only overrides egg prices (the sim override syntax is Section.key), so its header shows the new gear prices 2100/2400. Gear prices do not affect the sim.

## Result: all targets PASS on `current`, no sweep needed
Den level 40 median day 4.9 (target 4.0-6.0). First rebirth median day 24.7 (target 20-27), 60/60 within 120 days, 0 stuck. Second run is byte-identical (seeded).

## Checks
- lune run tests/run.luau: 754 passed, 0 failed
- stylua src tests tools, then stylua --check: clean
- selene src: 0 warnings, 0 errors
- luau-analyze: clean
- Studio (Edit, connected): Config.luau Source length 14066 = file's 14066 bytes. Hash not compared. Not committed.

## Open questions
None. Designer docs (decision file, GDD) already carry the values.

## Full sim output (lune run tools/sim/economy.luau)

## Scenario `current`: Config as it is (eggMaxTier Mythic since P2.4)

Config: eggPriceBase 400, eggPriceGrowth 1.26, upgradeCostBase 500, upgradeCostGrowth 1.35, rebirthMinTier Legendary, eggMaxTier Mythic, smoke 2100, decoy 2400

First rebirth: 60/60 players within 120 days; median day 24.7 (p10 15.7, p90 37.3).
Den level at the end: median 50; 0 stuck at max level without a Legendary.

| Den level | Upgrade cost | Egg price | Day reached (median) | Hours played | Glow/s on reaching |
| --- | --- | --- | --- | --- | --- |
| 2 | 500 | 504 | 0.7 | 0.2 | 8 |
| 5 | 1230 | 1008 | 0.7 | 0.2 | 24 |
| 10 | 5516 | 3201 | 0.7 | 0.3 | 33 |
| 15 | 25k | 10k | 0.8 | 0.4 | 54 |
| 20 | 111k | 32k | 0.9 | 0.4 | 70 |
| 25 | 497k | 103k | 1.4 | 0.6 | 151 |
| 30 | 2.23M | 326k | 1.7 | 1.0 | 362 |
| 35 | 10.00M | 1.03M | 2.7 | 1.7 | 604 |
| 40 | 44.84M | 3.28M | 4.9 | 3.5 | 949 |
| 45 | 201.06M | 10.43M | 10.7 | 7.5 | 1668 |
| 50 | 901.55M | 33.13M | 24.3 | 17.0 | 3722 |

| Day | Players still playing | Den level | Glow held at last session end | Egg price | Held / egg price |
| --- | --- | --- | --- | --- | --- |
| 1 | 60 | 23 | 23k | 65k | 0.6 |
| 2 | 60 | 32 | 335k | 517k | 0.9 |
| 3 | 60 | 36 | 6.56M | 1.30M | 5.0 |
| 5 | 60 | 40 | 26.37M | 3.28M | 9.3 |
| 7 | 60 | 42 | 54.92M | 5.21M | 10.1 |
| 10 | 58 | 44 | 78.95M | 8.28M | 8.6 |
| 14 | 56 | 46 | 144.62M | 13.14M | 13.9 |
| 21 | 43 | 48 | 229.33M | 20.87M | 13.8 |
| 28 | 22 | 48 | 421.49M | 20.87M | 18.1 |
| 42 | 4 | 49 | 595.33M | 26.29M | 22.6 |

Raid economy (all players): raid loot is 12.2% of Glow income; raiders took 11.7% of the passive Glow the dens earned.
Outgoing raids 7456 (50.2% won, 2389 revenge), critters stolen 3680; incoming attempts 7560, hits 2442, critters lost 2442; eggs 5106; 1103.1 h played.

Pace check (targets: design/decisions/economy-pace.md)
- Den level 40: median day 4.9 (p10 3.3, p90 6.9), median 3.5 h played; 60/60 players reached it. Target day 4.0-6.0: PASS
- First rebirth eligible (den level 50 + Legendary or better): median day 24.7 (p10 15.7, p90 37.3), median 17.9 h played; 60/60 within 120 days; 0 stuck. Target day 20-27, at least 90% of players, 0 stuck: PASS
- Glow held / egg price at last session end: day 7 10.1, day 28 18.1 (watch, no pass mark)

## Scenario `phase1-cap`: Config + eggMaxTier Uncommon (Phase 0-1, before P2.4)

Config: eggPriceBase 400, eggPriceGrowth 1.26, upgradeCostBase 500, upgradeCostGrowth 1.35, rebirthMinTier Legendary, eggMaxTier Uncommon, smoke 2100, decoy 2400

First rebirth: 0/60 players within 120 days; median day - (p10 -, p90 -).
Den level at the end: median 46; 0 stuck at max level without a Legendary.

| Den level | Upgrade cost | Egg price | Day reached (median) | Hours played | Glow/s on reaching |
| --- | --- | --- | --- | --- | --- |
| 2 | 500 | 504 | 0.7 | 0.2 | 6 |
| 5 | 1230 | 1008 | 0.7 | 0.3 | 14 |
| 10 | 5516 | 3201 | 0.8 | 0.3 | 14 |
| 15 | 25k | 10k | 0.8 | 0.4 | 18 |
| 20 | 111k | 32k | 1.3 | 0.6 | 33 |
| 25 | 497k | 103k | 1.7 | 0.9 | 60 |
| 30 | 2.23M | 326k | 2.7 | 1.7 | 91 |
| 35 | 10.00M | 1.03M | 6.3 | 4.2 | 137 |
| 40 | 44.84M | 3.28M | 16.7 | 11.8 | 225 |
| 45 | 201.06M | 10.43M | 69.7 | 50.2 | 265 |
| 50 | 901.55M | 33.13M | - | - | - |

| Day | Players still playing | Den level | Glow held at last session end | Egg price | Held / egg price |
| --- | --- | --- | --- | --- | --- |
| 1 | 60 | 19 | 10k | 26k | 0.6 |
| 2 | 60 | 28 | 436k | 205k | 2.9 |
| 3 | 60 | 31 | 1.23M | 410k | 4.1 |
| 5 | 60 | 33 | 3.69M | 652k | 5.8 |
| 7 | 60 | 35 | 4.92M | 1.03M | 4.2 |
| 10 | 60 | 37 | 10.37M | 1.64M | 6.2 |
| 14 | 60 | 39 | 19.45M | 2.61M | 9.0 |
| 21 | 60 | 41 | 33.72M | 4.14M | 8.7 |
| 28 | 60 | 42 | 37.24M | 5.21M | 7.6 |
| 42 | 60 | 43 | 58.68M | 6.57M | 8.7 |
| 60 | 60 | 44 | 100.01M | 8.28M | 12.1 |
| 90 | 60 | 45 | 127.64M | 10.43M | 12.2 |
| 120 | 60 | 46 | 45.10M | 13.14M | 3.4 |

Raid economy (all players): raid loot is 12.7% of Glow income; raiders took 11.4% of the passive Glow the dens earned.
Outgoing raids 36170 (50.2% won, 11958 revenge), critters stolen 18101; incoming attempts 34827, hits 12041, critters lost 12041; eggs 13076; 5269.6 h played.

Pace check (targets: design/decisions/economy-pace.md)
- Den level 40: median day 16.7 (p10 14.3, p90 20.7), median 11.8 h played; 60/60 players reached it. Target day 4.0-6.0: FAIL
- First rebirth eligible (den level 50 + Legendary or better): median day - (p10 -, p90 -), median - h played; 0/60 within 120 days; 0 stuck. Target day 20-27, at least 90% of players, 0 stuck: FAIL
- Glow held / egg price at last session end: day 7 4.2, day 28 7.6 (watch, no pass mark)

## Scenario `phase2`: Config + eggMaxTier Mythic (D-003)

Config: eggPriceBase 400, eggPriceGrowth 1.26, upgradeCostBase 500, upgradeCostGrowth 1.35, rebirthMinTier Legendary, eggMaxTier Mythic, smoke 2100, decoy 2400

First rebirth: 60/60 players within 120 days; median day 24.7 (p10 15.7, p90 37.3).
Den level at the end: median 50; 0 stuck at max level without a Legendary.

| Den level | Upgrade cost | Egg price | Day reached (median) | Hours played | Glow/s on reaching |
| --- | --- | --- | --- | --- | --- |
| 2 | 500 | 504 | 0.7 | 0.2 | 8 |
| 5 | 1230 | 1008 | 0.7 | 0.2 | 24 |
| 10 | 5516 | 3201 | 0.7 | 0.3 | 33 |
| 15 | 25k | 10k | 0.8 | 0.4 | 54 |
| 20 | 111k | 32k | 0.9 | 0.4 | 70 |
| 25 | 497k | 103k | 1.4 | 0.6 | 151 |
| 30 | 2.23M | 326k | 1.7 | 1.0 | 362 |
| 35 | 10.00M | 1.03M | 2.7 | 1.7 | 604 |
| 40 | 44.84M | 3.28M | 4.9 | 3.5 | 949 |
| 45 | 201.06M | 10.43M | 10.7 | 7.5 | 1668 |
| 50 | 901.55M | 33.13M | 24.3 | 17.0 | 3722 |

| Day | Players still playing | Den level | Glow held at last session end | Egg price | Held / egg price |
| --- | --- | --- | --- | --- | --- |
| 1 | 60 | 23 | 23k | 65k | 0.6 |
| 2 | 60 | 32 | 335k | 517k | 0.9 |
| 3 | 60 | 36 | 6.56M | 1.30M | 5.0 |
| 5 | 60 | 40 | 26.37M | 3.28M | 9.3 |
| 7 | 60 | 42 | 54.92M | 5.21M | 10.1 |
| 10 | 58 | 44 | 78.95M | 8.28M | 8.6 |
| 14 | 56 | 46 | 144.62M | 13.14M | 13.9 |
| 21 | 43 | 48 | 229.33M | 20.87M | 13.8 |
| 28 | 22 | 48 | 421.49M | 20.87M | 18.1 |
| 42 | 4 | 49 | 595.33M | 26.29M | 22.6 |

Raid economy (all players): raid loot is 12.2% of Glow income; raiders took 11.7% of the passive Glow the dens earned.
Outgoing raids 7456 (50.2% won, 2389 revenge), critters stolen 3680; incoming attempts 7560, hits 2442, critters lost 2442; eggs 5106; 1103.1 h played.

Pace check (targets: design/decisions/economy-pace.md)
- Den level 40: median day 4.9 (p10 3.3, p90 6.9), median 3.5 h played; 60/60 players reached it. Target day 4.0-6.0: PASS
- First rebirth eligible (den level 50 + Legendary or better): median day 24.7 (p10 15.7, p90 37.3), median 17.9 h played; 60/60 within 120 days; 0 stuck. Target day 20-27, at least 90% of players, 0 stuck: PASS
- Glow held / egg price at last session end: day 7 10.1, day 28 18.1 (watch, no pass mark)

## Scenario `before-f17`: Config + the pre-F17 egg prices (150, 1.32)

Config: eggPriceBase 150, eggPriceGrowth 1.32, upgradeCostBase 500, upgradeCostGrowth 1.35, rebirthMinTier Legendary, eggMaxTier Mythic, smoke 2100, decoy 2400

First rebirth: 60/60 players within 120 days; median day 20.7 (p10 8.7, p90 47.7).
Den level at the end: median 50; 0 stuck at max level without a Legendary.

| Den level | Upgrade cost | Egg price | Day reached (median) | Hours played | Glow/s on reaching |
| --- | --- | --- | --- | --- | --- |
| 2 | 500 | 198 | 0.7 | 0.1 | 16 |
| 5 | 1230 | 455 | 0.7 | 0.1 | 43 |
| 10 | 5516 | 1824 | 0.7 | 0.2 | 182 |
| 15 | 25k | 7313 | 0.7 | 0.3 | 586 |
| 20 | 111k | 29k | 0.8 | 0.3 | 586 |
| 25 | 497k | 117k | 0.8 | 0.3 | 586 |
| 30 | 2.23M | 471k | 0.9 | 0.4 | 648 |
| 35 | 10.00M | 1.89M | 1.7 | 0.8 | 935 |
| 40 | 44.84M | 7.56M | 2.7 | 1.9 | 1420 |
| 45 | 201.06M | 30.29M | 7.7 | 5.4 | 2414 |
| 50 | 901.55M | 121.40M | 19.7 | 14.6 | 4600 |

| Day | Players still playing | Den level | Glow held at last session end | Egg price | Held / egg price |
| --- | --- | --- | --- | --- | --- |
| 1 | 60 | 31 | 337k | 621k | 0.8 |
| 2 | 60 | 37 | 9.11M | 3.29M | 2.2 |
| 3 | 60 | 40 | 23.03M | 7.56M | 3.9 |
| 5 | 60 | 43 | 44.72M | 17.39M | 4.1 |
| 7 | 60 | 44 | 85.83M | 22.95M | 4.0 |
| 10 | 49 | 45 | 110.85M | 30.29M | 4.4 |
| 14 | 41 | 47 | 142.26M | 52.78M | 4.1 |
| 21 | 28 | 48 | 151.85M | 69.67M | 3.2 |
| 28 | 18 | 49 | 210.19M | 91.97M | 3.8 |
| 42 | 9 | 49 | 109.03M | 91.97M | 1.0 |
| 60 | 2 | 50 | 806.75M | 121.40M | 8.8 |

Raid economy (all players): raid loot is 12.7% of Glow income; raiders took 10.5% of the passive Glow the dens earned.
Outgoing raids 7071 (50.5% won, 2145 revenge), critters stolen 3541; incoming attempts 6773, hits 2190, critters lost 2190; eggs 5712; 1037.2 h played.

Pace check (targets: design/decisions/economy-pace.md)
- Den level 40: median day 2.7 (p10 1.7, p90 6.7), median 1.9 h played; 60/60 players reached it. Target day 4.0-6.0: FAIL
- First rebirth eligible (den level 50 + Legendary or better): median day 20.7 (p10 8.7, p90 47.7), median 15.2 h played; 60/60 within 120 days; 0 stuck. Target day 20-27, at least 90% of players, 0 stuck: PASS
- Glow held / egg price at last session end: day 7 4.0, day 28 3.8 (watch, no pass mark)

## Follow-up: review 16 tools nits (tools only)
- tools/sim/onboarding.luau: the baseline row is now the real `eggPrice(1)` (400), prepended after the probe load. The old 150 was a real discount. Header comments reworded. Rows for 10/40/50/60/75 are unchanged.
- New baseline wait (buyEggPrice = no discount): buyEgg at 6:55 (floor) / 7:34 (studio), stealHome mean 4:27 / 5:21 across starter rates.
- buyEggPrice 10 still has 0 s idle after the first Collect: buyEgg at 0:35 (floor = collect 30 + 5) and 1:18 (studio = 69 + 9), as in design/decisions/first-collect-wait.md.
- tools/sim/economy.luau: `phase2` note says it is the same as `current` since P2.4; `before-f17` note adds "(gear prices not simulated)". The `current` Pace check is unchanged (PASS).
- stylua format and --check clean; `lune run tests/run.luau` 754 passed, 0 failed; selene 0 warnings; luau-analyze clean. Not committed.
