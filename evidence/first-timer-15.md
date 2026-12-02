# First-timer 15: F18 world art (phone 801x413 touch, tablet not run)

Setup: StudioMemoryProfiles=true (fresh profile, cleared afterwards), Play. src/ untouched. No fun judgement made. Times are approximate (tool round-trips, not a stopwatch).

Screens: first-timer-15-spawn.jpg, -02-hatch-reward.jpg, -03-banner-pill.jpg, -04-second-hatch.jpg, -05-walking-stall-marker.jpg, -06-at-stall-no-prompt.jpg, -07-hud-shop.jpg

## Verdicts
- shop and next goal visible within 10 s: NO for the shop, YES for the goal.
- the world reads clearly: NO (HUD yes, world mostly no).

## 1. Spawn
- First look: the centre card "Hatch your free egg / Hatch it!" (big yellow button). Next goal obvious in about 2 s.
- The 3D world at spawn is a dark void with a cyan path and distant neon strips. The gold SHOP pill and the stall are NOT in the spawn frame (camera faces away/low; the card covers the middle). Only after the card is dismissed does a tiny "SHOP" sign appear far off. Shop location from the world: not seen in 10 s (about 40 s to first notice, and only the HUD green Shop button shows it by label).
- First reward (free egg, Lantern Snail) about 40-60 s of wall time, my first tap missed (my coordinate error), real child would be about 5-10 s.
- Pill vs hint banner: they DO overlap. After hatching, the banner ("Your Glow is filling up..." / "Tap Buy Egg...") sits on top of the gold pill and cuts the top half of it, so only a yellow blob shows under the banner. Near the stall the pill is huge (fills the top third) and the "SHOP" letters are half covered by the banner for the whole walk. They compete.

## 2. Following the next step (about 1 min)
- Free egg, Collect, Buy Egg worked; second egg was Static Crab (Rare). Banner steps were clear ("Tap Buy Egg to get a second critter").
- Then banner says "Walk to the glowing den" with a floating "Glowing den 20" marker over my stall area. I was already standing in my own den; confusing. The marker, the critter name tags ("Common", "Static Crab Rare", "Lanter..."), the pill and the banner are all stacked in the same upper-middle area and overlap each other.
- Critters I just hatched are not visible near spawn; nothing in the world shows where they went until I walked to the den.
- Collect counter ran to 1.1K "waiting" while Glow stayed 6; nothing told me to tap Collect again (banner said wait). Hint text was stale.
- Big oversized foreground blobs (glowing white/red/yellow shapes) fill the bottom of the screen while walking in the den; unclear if props or critters. The ground is near-black so pads/paths barely read.

## 3. The stall
- The 3D stall looks like a market stall with a green "SHOP" sign, so it reads as shop from close up. The gold pill is readable as "SHOP" only if the banner is not on it.
- BROKEN: no tap target. Standing 6 studs from ShopStall the ProximityPrompt (Enabled, dist 14) has a 132x72 billboard centred on the stall pivot (screen 397,202), but nothing was drawn on screen (it is hidden inside/behind the stall geometry). Tapping there did nothing; Menu.Shop stayed hidden. A phone player cannot open the shop from the stall. I did not find how.
- The green HUD Shop button worked first try and explained Glow/Collect in plain words; it is the only working way I found.

## Confusions ranked
1. Stall prompt not visible/tappable on phone; the 3D shop does nothing.
2. Shop pill is hidden by the hint banner and not in the spawn view; world is too dark to show where anything is.
3. "Walk to the glowing den" plus the marker/name tags/pill overlapping in one cluster, when already in the den.

## Text a nine-year-old may not follow
- "Tap Collect to bank it (add it to your total)" (Shop intro; "bank" is jargon, though explained).
- "Walk to the glowing den" when you are in it.

## Other
- Buttons: none cut off or under controls at 801x413; HUD Shop/Critters/Den/Raid Log are about 67x67 studs-px. Shop panel on phone: Buy button is clipped at the bottom with "More" below it (scroll).
- Tablet: not run (not requested in this brief).
