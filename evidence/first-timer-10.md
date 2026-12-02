# First-timer 10: raid gear (gear bar + Shop gear), phone 801x413 touch

Status: PARTIAL. Shop gear seen and judged. Gear bar in a live raid, using it, and cooldown were NOT observed (turn limit). Nothing in src/ or features.json changed. Play stopped; StudioMemoryProfiles still true (read true before Play, never changed).
Setup: empty memory profile, free egg hatched, GearTestHook `level 1` and RaidTestHook `seed`/`grab` (setup hooks). Tap offset: request x = GUI x + 47, y = AbsolutePosition y.
Judging fun is not possible; these are observations only.

## Confusions, ranked
1. Shop gear cards say nothing about what the gear does. Each card is only a name, "Need 2.5K more Glow" and a button "Get 2.5K Glow". A child cannot tell what Grapple, Smoke bomb, Decoy or Speed coil do before spending. (Read every TextLabel in Menu.Shop: no description text exists.) Shots: first-timer-10-1d-shop-grapple-smoke-decoy.jpg, first-timer-10-1e-shop-coil-lockpick.jpg.
2. Gear is out of reach for a new player and the Shop does not say how long. Prices 1.5K to 3K Glow against +2 Glow/s on the first critter (about 12 to 25 minutes of waiting). The only hint is "Need 2K more Glow". Nothing says that gear helps while raiding, or when to come back.
3. Names change between screens: Shop "Smoke bomb" / "Speed coil" / "Lockpick" vs bar "Smoke" / "Coil" / "Pick" (Strings.luau gearSmoke, gearSpeedCoil, gearLockpick). A child cannot match the Shop card to the bar button. "Lockpick" shows a grey "Not available now" with "Not owned": reads as broken, not as "coming later".
4. Shop layout at phone size: the yellow "More" scroll arrow sits on top of the Grapple and Decoy Buy buttons while scrolling (first-timer-10-1c-shop-gear-header-more-overlap.jpg, first-timer-10-1d-...). It covers the price on the button a child is meant to tap. Also the "Robux" header shows "Nothing to show right now" as a section a child must scroll past before reaching gear. All shop text TextSize reads 8 in Studio (scaled), headline text small on the card notes ("Need 2K more Glow" looks about 9 px high in the shot).
5. Raid Log opens on top of the Shop. The tutorial strip had the Raid Log button next to Shop; tapping Shop appeared to do nothing because the Raid Log panel was already open over it, and the Shop panel (yellow header, red X) showed behind. I could not close either by an obvious tap. Shot: first-timer-10-1b-shop-hidden-under-raidlog.jpg. (Possibly my own earlier mis-tap opened Raid Log, but a child would hit the same stack.)
6. The Gear bar did not appear after I raised gear to level 1 after load and grabbed a critter (screenshots 2a: "Carrying Dusk Mouse (Common)", no gear buttons at all). Cause from GearController.luau: the bar only fetches GetGear at start (4 tries, about 0/5/15/30 s), on raidStarted, and after a Shop upgrade. The test hook grab fires no raidStarted, so it never refreshed. A real player who buys gear in the Shop calls refresh(), so likely fine in real play, but I did not confirm a real buy-then-raid. Needs a second look by someone who can restart Play and set `level 1` within the first 30 s.

## Questions asked, answers
- Would a child know what each gear does: no from the Shop (no description). Unknown on the bar (not reached).
- Know it is on cooldown and when ready: NOT OBSERVED. Code only: bar slot shows a shade and a number (secs text), with an x charges badge; the toast text for a refused tap is "Not ready yet" (no number in the string).
- Anything under the thumbstick, jump button, top bar, bottom corners: NOT OBSERVED for the bar (not shown). From code, the bar is anchored bottom right with RIGHT_CLEAR, ends left of the action column; the "Gear" Info button gets a position of about (651,34) in GUI space when visible, which is top right, near the settings cog, unlike the comment in the code ("bottom-right"). Not verified visually.
- Shop panel itself: covers the middle of the screen, leaves thumbstick, jump and left button strip free. The right side Odds / Buy Egg / Collect chips peek out behind the panel edge (see 1-shop-top).

## Screenshots (phone size 801x413, in /Users/kianmalakooti/Code/raid-night/evidence/)
- first-timer-10-0-start.jpg: first screen, "Hatch your free egg"
- first-timer-10-1-shop-top.jpg: Shop top, Night egg and Den level 1 (needs Glow)
- first-timer-10-1b-shop-hidden-under-raidlog.jpg: Raid Log over the Shop
- first-timer-10-1c-shop-gear-header-more-overlap.jpg: "Raid gear" header, More button over the Grapple button
- first-timer-10-1d-shop-grapple-smoke-decoy.jpg
- first-timer-10-1e-shop-coil-lockpick.jpg
- first-timer-10-2a-carrying-no-gear-bar-yet.jpg: carrying a critter, no gear bar shown

## Not done
Tablet repeat; gear bar in a live raid; tapping a gear button; watching a cooldown; the grapple reticle; checking that the bar is clear of the thumbstick/jump/top bar. Suggest: stop/start Play, run GearTestHook `level 1` within 5 s of client load, then RaidTestHook seed, teleport to (-49,4,-51), wait 3 s, grab 2 1 (grab straight after teleport gives TooFast).
