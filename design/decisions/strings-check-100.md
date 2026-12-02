# Strings check 100: new child-facing copy (handoff 99, step 4)

2026-12-01. Designer pass on the new wording from the pre-final ui pass (handoff 98). Nothing in `src/` was edited. Every replacement below is **proposed**. The ui-builder applies it and the playtester sees it at 801×413.

- **Where the keys are:** `src/Client/Hud/Strings.luau`, not `src/Shared` (no Strings module exists there).
- **Note used:** Playbook `20 Core Loop and First Session.md`, "The first minute": show, don't tell. Hand over control immediately. Guide with buttons and arrows rather than text. The note has no copy rules beyond that, so each line was judged on four tests:
  - (a) Short.
  - (b) A 9-year-old can read it: no words the game never taught.
  - (c) Says what to do next, where the line is an instruction.
  - (d) Fits its container at phone size.
- **Containers checked in code:**
  - Toast (`Raid/Toast.luau`): 300×44. Over 34 characters it becomes 380×62, two lines, TextScaled.
  - Event pill: 150×45. Its second line uses caption size.
  - Hatch look chip and odds line (`HudController` ~1182–1203).
  - Rebirth card (`RebirthController`): fixed row heights of 40, 58 and 78 px.
  - Den-panel Rebirth reason line: 34 px.
  - Event panel how-to line: auto height.
- **Character counts** use the real values: "Haunted Moon" for the event name, x1.5 for the first rebirth, Moonlit 13%.

## Results

| Key | Current | Verdict | Proposed |
|---|---|---|---|
| `goalRaid` | Try a raid! Tap Raid and take a critter from another den | Pass (56 chars). Says what to do, names the button, and matches the other hint-banner lengths (obWait 55, obRaidLog 75). Note 1 covers desktop. | (no change) |
| `eventStart` | {name} is here! Walk into the glowing wisps to get Moon Shards | **Change.** 68 chars with "Haunted Moon", which overfills the two-line toast (about 34 per line), so TextScaled shrinks it below the other toasts. This shorter version is fixlist 51's own text. | {name} is here! Walk into glowing wisps for Moon Shards |
| `eventHowTo` | Walk into glowing wisps to get Moon Shards. They never run out. | **Change.** "They never run out" is unclear (wisps? shards?) and reads as false: `dailyShardCap = 600` ends pickups for the day with "That is all the shards for today". Fixlist 51 meant "shards never expire". | Walk into glowing wisps to get Moon Shards. You keep your shards. |
| `eventPillGoal` | {item}: {have}/{need} | Pass. "Moon Egg: 40/60" is 15 chars and fits the 150 px pill at caption size. It is the pattern fixlist 51 asked for. Adding "shards" (22 chars) would not fit. See note 2 for a separate problem with the pill. | (no change) |
| `hatchLookGlow` | x{n} Glow | Pass. "Moonlit!  x2 Glow" / "Shiny!  x1.5 Glow" is short and sits beside the "+{rate} Glow every second" line. This is what fixlist 53 asked for. | (no change) |
| `hatchLookOdds` | {look} chance: {pct} | Pass. "Moonlit chance: 13%" is short and shows the odds on screen, as the CLAUDE.md rule requires. | (no change) |
| `rebirthButton` | Rebirth | Pass. | (no change) |
| `rebirthWhy` | Start your den over with +50% Glow, forever | Pass. This is fixlist 36's own text, and 43 chars fits the 34 px line. Note 3 covers the hard-coded 50. | (no change) |
| `rebirthTitle` | Rebirth | Pass. | (no change) |
| `rebirthKeepHead` | You keep | Pass. | (no change) |
| `rebirthKeep1` | Every critter you own and all your gear | Pass. It answers a child's biggest worry first. | (no change) |
| `rebirthGainHead` | You get | Pass. | (no change) |
| `rebirthGain1` | +50% Glow from every critter, forever (now {to}) | **Change.** "(now x1.5)" reads as if the player already has x1.5, but {to} is the multiplier after rebirth. It also hard-codes 50. The replacement is 37 chars instead of 47, uses only {to} (already passed in `openCard`), and +50% stays in `rebirthWhy`. | Your critters earn {to} Glow, forever |
| `rebirthGain2` | +1 Vault slot. Raiders can't take critters in the Vault | Pass. Matches `Economy` (`vaultSlots += 1`) and explains Vault in the same line. | (no change) |
| `rebirthResetHead` | Starts over | Pass. | (no change) |
| `rebirthReset1` | Your Glow and stored Glow go to 0 | **Change.** "Stored Glow" is never shown to players; the HUD calls it Collect / "{n} waiting". The replacement is 37 chars instead of 33. Check that the 78 px block still fits at 801×413. | Your Glow goes to 0, collected or not |
| `rebirthReset2` | Den level back to 1, so only 6 spots. Extra critters wait in your Bag | Pass. Correct: `Economy.padCount(1) = 6`. Bag is explained in the legend under it. Note 3 covers the hard-coded 6. | (no change) |
| `rebirthConfirm` | Rebirth now | Pass. | (no change) |
| `rebirthWorking` | ... | Pass. | (no change) |
| `rebirthCancel` | Not now | Pass. | (no change) |
| `rebirthFailed` | Can't rebirth right now | **Change.** Only shown when the server gives no reason, and it does not say what to do next. The replacement is 33 chars and fits the 22 px status line. | Can't rebirth now. Try again soon |
| `rebirthDone` | REBORN! | Pass. | (no change) |
| `rebirthDoneSub` | Upgrade your den again. Your critters earn {pct} more Glow now. | **Change.** The next step is good. But {pct} is the step (50%), which is only right for the first rebirth: on the second, x1.5 to x2 is about 33% more. `celebrate()` already passes {to}, so no code change is needed. 57 chars instead of 63. | Upgrade your den again! Your critters now earn {to} Glow. |
| `rebirthTap` | Tap to close | Pass. See note 1. | (no change) |

**Totals:** 24 keys checked, 18 pass, 6 need a change (`eventStart`, `eventHowTo`, `rebirthGain1`, `rebirthReset1`, `rebirthFailed`, `rebirthDoneSub`). All six are string-only edits. Every placeholder they use is already passed by the calling code.

## Notes for the producer (not wording; no change made)

1. **"Tap" on desktop.** `goalRaid` has no `Pc` variant, unlike its siblings (`obCollectPc`, `obBuyEggPc`). A keyboard player reads "Tap Raid". Proposed: add `goalRaidPc = "Click Raid and take a critter from another den"` and pick it in `OnboardingMath.goalFor` when `desktop`. This adds a new key, so it goes to the ui-builder and is not part of this check. `rebirthTap` has the same issue but matters less.
2. **The event pill never shows time left.** `EventMath.goal` returns the first egg row that is not sold out. `moon_egg` has no `limitPerEvent`, so the goal line replaces `eventPillTime` for the whole event, until "Ending". Proposed: show the goal and the time on alternate ticks, or show time once the player can afford the egg. This is for the ui-builder and does not block F23 wording.
3. **Numbers written into copy.** `rebirthWhy` contains "+50%" (`Config.Income.rebirthMultiplierStep`). `rebirthReset2` contains "6" (`Economy.padCount`). Both are right today, but they will be wrong if tuning changes. Proposed: format them from the config value the next time the ui-builder touches `RebirthController`.
4. **Owner flag (children).** Rebirth sets a child's Glow to 0 and cannot be undone. The card lists what you keep first and has a separate "Rebirth now" button with "Not now" beside it, which is adequate. No price or odds wording changed in this check.
