# first-timer-08: raid portal and one async raid (F08 after fix round 2), phone 801x413 touch

Setup: fresh mock profile, StudioMemoryProfiles true (kept), StudioAsyncRaids true during Play only (cleared). Seed: MatchmakingTestHook "seed" (cannot seed one den; gives -1000101 power 60 ordinary, plus -1000102 power 1000 with a Revenge tag). No temp Scripts. Tablet pass: not reached (turn budget). I cannot judge fun; these are observations. Tap offset x+47 used (note: y must be GUI y, not screenshot y; screenshots are 1208 wide with ~41 px top inset).
Screenshots: evidence/first-timer-08-01-start.jpg ... -09-escaped-result.jpg.

## Steps
1. Portal (-04): readable. "Pick a den / Dens close to your power", "Den strength 1K / 60", "A little Glow", Revenge on its own row, green Raid / red Revenge buttons, no clipping. Left: close glyph still a "%"-like mark (board-known); the hatched-egg card's gold border still peeks out behind the portal; right half of panel empty; "Den strength" still unexplained (no word on how many critters you can take or that you lose nothing).
2. In raid (-05): timer 2:57 visible, goal chip "1 critter inside. Grab it, then run to the gate!", arrow box "Critter 54m" with a drawn arrow. No hint pill or top pill overlap. Clear. Still a black void; the critter is not in view at spawn, only the arrow says where.
3. At pad (-06): orange "Steal / Hold" chip appears top right, directly above the Odds panel (touching it). Holding it grabbed. Chip text says "Steal", goal text says "Grab": two words for one thing. Then (-07) "Carrying Dusk Mouse. Run to the gate!", arrow turns green "Gate 62m". Clear.
4. Result: first attempt (-08) ended "CAUGHT! / Left empty-handed / Got to 1m from gate | Time left 2:34". Server log: dropped dusk_mouse (TooFast) then ended Retreat. Cause was my navigation tool at 3x speed, not a player action; but the card said "Left empty-handed" although I was carrying the critter and "CAUGHT!" does not say why. "Raid again" worked (portal reopened in one tap). Second attempt at 1x speed: "ESCAPED! / Escaped with Dusk Mouse! / Dusk Mouse is now in your den / You also took 9225 Glow" (-09). Glow counter 9.2K, +2 Glow/s.
   - Glow 9225 vs card label "A little Glow": still misleading (seeded den has large stored Glow).
   - Does not say which tab/where to see the critter beyond "in your den".

## First-timer-07 problems
1. Stale "Tap Collect" hint over raid/result and covering the timer and result title: FIXED (no hint pill in raid or on result).
2. Portal jargon ("Power 60", "Small stash"), Revenge pill clipping Power text: MOSTLY FIXED ("Den strength", "A little Glow", own Revenge row). Strength still unexplained; Glow label still off from the real take.
3. Nothing says what to do inside raid / hidden timer / odd arrow glyphs: FIXED (goal line, visible timer, drawn arrow).
4. Steering/leaving ended raid with unclear message: PARTLY. Wording better in code ("stay close to pads"), but I did not see the Left card. I saw a Retreat/TooFast card titled "CAUGHT!, Left empty-handed" while carrying: confusing. Real thumbstick steering by a child not exercised (used navigation tool).
5. Grab prompt invisible, "Dusk Mouse (Common)" clipped behind pill: FIXED (Steal Hold chip visible on pad; top pill hidden during raid).

## Remaining small items
Steal chip jammed against Odds panel; "Steal" vs "Grab" wording; close glyph, More pill, Bag (board-known); result lacks "check Critters" cue; hatch/free-egg card stays behind the portal (gold border).

Verdict: yes, a new player can probably raid without help on this path (goal line plus visible chip). Not observed: real thumbstick walk, tablet size.
