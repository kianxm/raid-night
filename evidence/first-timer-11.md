# first-timer-11: F13 opt-in card (phone, iPhone XR 801x413)

Setup: StudioMemoryProfiles + StudioAsyncRaids on, flag on via NotificationTestHook only, MatchmakingTestHook seed. Fresh profile. Studio at HEAD. No scripts edited. Flag reset to Config afterwards (`override nil, effective false`), play stopped.
Screenshots: evidence/first-timer-11-NN-*.jpg (19 files, same folder; Studio capture is 1208x558, scaled from 801x413).

## Step 1: first raid and the opt-in card (reached)
- Path: free egg (Crumb Rat) -> collect -> buy egg (Aurora Pup, lucky) -> walk to glowing den, hold Steal -> carry home -> Raid Log tip -> Raid portal -> only target was the seeded "Revenge" den -> walked to pad, held Steal, ran to gate -> card appeared (17-optin-card).
- Time to first reward: about 20-25 s from spawn (Hatch tap -> Crumb Rat popup). My tool latency inflates this; not a stopwatch number.
- Card text: "Raid alerts / Want to know when someone raids you back? / One ping a day at most, naming who hit you and what they took." plus example "@Raider stole your critter. Get it back?", buttons "Not now" and "Yes, ping me", footer "Roblox will ask you to confirm next."
- Clear: what it asks and why (revenge ping), the example message, what each button does. The "ping" wording is mildly jargon for a 9-year-old; "Roblox will ask you to confirm next" is unexplained.
- Size: card 520x327 in an 801x413 viewport (65% wide, 79% tall). It overlaps the left menu strip (card x 140-660, strip reaches about x 165): the Raid Log label and Glow counter are partly covered. Not covering the joystick or bottom corners. Footer line is about 16 px box, text renders very small at phone size (about 9-10 px). Title and buttons are fine.
- The card pops up on top of the raid result. I did not see a raid result screen at all (RaidResult reported Visible=true but the card covered it, or it never showed). The child is asked for a permission before seeing what they won. Not confirmed which; needs a re-look.

## Step 2: "Not now", then ~1 minute (reached)
- Tap "Not now": card closes at once, HUD normal (18-after-not-now). `state`: pending false, shown false, accepted false, promptedAt nil.
- 45 s later: nothing reappeared, no nag, no toast (19-a-minute-later). No confusion from the card itself.

## Step 3: launchData / Raid Log from a notification
NOT REACHED (turn limit). Not run: `launchData`, row highlight, Raid Log screen judgement. Nothing from handoff/42 about the highlight was re-verified.

## Other confusions seen on the way (not F13)
1. Tutorial "Carry it home" shows "Your den / Turn around" with arrows; the den is 40 studs from the glowing den but the player's own den (Den1 at -102,-64) was not in view. I walked the wrong way twice (to x=-42 and x=0) before finding it. Next step was not obvious. (10-carry-home-turn-around)
2. Raid portal opened with a "Lockdown / Tap it to lock raiders out for a while" bubble covering the "Pick a den" title and the Refresh button (12-portal-lockdown-tooltip, gone after about 1 s). The Lockdown/Odds/Buy/Collect column also peeks out cut off behind the portal panel (13-portal).
3. On a brand-new profile the portal listed one den only, labelled "Revenge", with "A little Glow" and "Den strength 1K". A first-timer has no idea what they are taking revenge for (seed artefact, but the same screen).
4. In-raid HUD: the right column stacks Steal, Lockdown, Odds, Buy Egg, Collect (5 items) and Steal sits tight under the settings gear. Raid scene is very dark; the compass arrow card "Critter 54m" overlaps the character's head (14-raid-start, 15-on-pad). "Hold" on Steal is only a label.
5. "Collect 2.3K waiting" climbs to 20K+ while Glow stays 16, and the tutorial does not say to collect again after the raid.
6. During the raid the Raid and Raid Log buttons disappear from the left strip (Shop/Critters/Den remain).

## Tablet pass
Not done in this run.
