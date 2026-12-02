# first-timer-09: raid log and revenge (F09), phone 801x413 touch, main 0b46e63
Setup: StudioMemoryProfiles true (kept), StudioAsyncRaids true during Play (cleared). Temp Script ZZ_Driver (deleted) seeded, after the player's profile loaded: user 2 pad critters + stored 1000, raider -1000801 (shielded 4 h, power low), then EscrowService.transferAsync (Committed): raidLog row "Raider took Dusk Mouse and 250 Glow", token not spent. After that, taps only. Tap offset: request x = GUI x + 47, y = GUI y. Tablet pass: not run (not asked this round). Cannot judge fun.
Screens (evidence/): first-timer-09-01-join, -02-raid-log, -03-revenge-started, -04-at-pad-steal-chip, -05-carrying, -06-escaped-result, -07-back-in-den, -08-log-after-revenge, -09-dead-pill-tap-nothing (.jpg).

## 1 Joining
- Seconds to first reward: not measurable (reward was seeded); seed to log open took 3 taps. Revenge raid start to escape result about 40 s of play (ran by navigation tool).
- First screen (-01) shows only "Hatch your free egg", Glow 0, +0 Glow/s. No toast, banner or badge says "you were raided", by whom, or what you lost. The red Raid Log button has no New/dot badge. Caveat: my seed ran after profile load, so the login-time badge (scenario 15 run C) could not fire; this may be a seeding artefact, not a bug.
- A child has to guess that "Raid Log" (bottom of the left menu, red) is where to look. The big egg card pulls the eye first. Next step is not obvious without a login cue.
## 2 Raid Log and Revenge button (-02)
- Row text clear: "Raider took Dusk Mouse and 250 Glow", "1m ago . Revenge open", red New pill. Replay / Report / Revenge: three similar buttons; Revenge is the red one.
- Nothing says Revenge is free, ignores the shield, or pays a bit more. "Revenge open" is tiny grey text and unexplained. The raider is shielded, but the player is not told that normal raiding is blocked and Revenge is the way in.
- "Replay" and "Report" are not explained (Report is unusual for a child).
- Tapping Revenge starts the raid at once, no confirm: fine for speed.
## 3 Taking revenge (-03 to -06)
- In raid: timer, "Revenge! Grab a critter, then run to the gate!", arrow box "Critter 54m". Clear. Scene is a black void; critter not in view at start (arrow carries it).
- Orange "Steal / Hold" chip (-04) appears above the Odds panel; a touch-hold on it for 3 s grabbed. Chip says Steal, goal text says Grab. Hold is not shown as a progress bar except a thin line.
- Result (-06): "ESCAPED! Escaped with Dusk Mouse! Dusk Mouse is now in your den. You also took 299 Glow." Clear. The word "revenge" is not on the result, and it does not say the Revenge is now used up. Glow 299 shows, but "+0 Glow/s" until back in den.
- Back in den (-07): hint pill still says "Hatch your free egg"; no cue to check Critters for the new one.
- Reopened log (-08): new top row "You took Dusk Mouse from Raider". Original row now has a dark pill labelled "Revenge" (the instance text is "Revenge taken" but TextScaled at 80x24 with TextSize 8, TextFits false, so it renders cut to "Revenge"). Confirmed the known finding. It looks like a dimmed copy of the button, not a "done" state. Tapping it does nothing and says nothing (-09). The red "New" pill is still on the old row after the log was opened and used.
## 4 Words, cut-offs, overlaps
- Words a nine-year-old may not know: "Revenge open", "Report", "Replay" (mild); no explanation of shield.
- Cut off: "Revenge taken" pill (above). Close X still looks like a "%" glyph (known).
- Panel covers the Odds/Buy Egg/Collect strip and sits close to the jump button; "To my den" sits above the jump button, not on it. Nothing under the thumbstick or top left in the log or raid. Left menu stays top-left (Raid, Shop, Critters, Den, Raid Log): not blocked.
- Odds/Buy Egg/Collect clutter stays on screen during the raid.
## Verdict
A new player could take revenge without help only if they find the Raid Log by themselves; with no login cue (seeded here) it is doubtful. Once the log is open, Revenge is easy to tap and the raid is guided.
## Restore
Play stopped; ZZ_Driver deleted; StudioAsyncRaids cleared; StudioMemoryProfiles true. src/ untouched.
