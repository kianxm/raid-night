# First-timer 16: F18 re-test after fix round 2 (phone 801x413 touch, tablet not run)

Setup: ServerStorage attribute StudioMemoryProfiles=true (fresh profile), cleared afterwards. src/ untouched. No fun judgement. Times approximate (tool round trips).
Screens: first-timer-16-spawn.jpg, -02-hatch-reward.jpg, -03-banner-pill.jpg, -04-den-marker-over-pill.jpg, -05-walking.jpg, -stall.jpg, -06-raid-portal-misopen.jpg

## Verdicts
- shop and next goal visible within 10 s: YES (goal: "Hatch your free egg" card, about 2 s; shop: green HUD Shop button at once, 3D stall/gold SHOP pill only after the card is dismissed, not in the spawn frame).
- the world reads clearly: MOSTLY YES (starry sky, lamp posts, cyan path and neon edges, stall with green sign). Better than run 15 (void). Ground is still very dark. No giant glowing blobs seen this run.
- 3D stall opens the shop by tap: NOT REACHED (inconclusive). See below.

## Observations
1. Spawn: card in centre, HUD left (Raid/Shop/Critters/Den/Raid Log, Glow 0), Buy Egg/Collect right. Nothing cut off or under the thumbstick/jump. No pill in spawn frame, so no overlap yet.
2. After "Nice!" the gold SHOP pill + stall appear ahead; the banner ("Tap Collect to add your Glow to your total") sits just above the pill, edges touch but the pill text is fully readable. Fixed vs run 15.
3. Banner steps clear: Collect, then Buy Egg (got Puddle Newt, Common, odds shown), then "Walk to the glowing den".
4. Problem: the "Glowing den 60" marker (screenshot -04) sits on top of the SHOP pill and hides its lower half; later shows "Glowing den / Close" while I was already inside my den. Banner text "Walk to the glowing den" is wrong when standing in it.
5. Critter name tags ("Common", "Toad Common") stack under the pill in the same area, partly overlapping.
6. Collect counter kept growing (358 waiting) while Glow stayed 8; banner stayed on "Walk to the glowing den", nothing prompted Collect again. Stale hint.
7. Stall at 10 studs: ShopPrompt enabled (range 14). The ShopPromptButton billboard is the gold SHOP pill itself (150x56 Button, visible, Active). So a tappable target now exists and is drawn. I could NOT verify the tap: my synthetic taps (via instance_path on a billboard, which resolves to 0,0) hit the HUD Raid button and opened the Raid Portal, which my later close attempts (path and raw coords) did not dismiss before I was told to stop. This is a test-tool problem, not proof of a game bug, but the shop-by-tap result is unverified.
8. Raid Portal text "No dens to raid right now. Tap Refresh in a minute, or earn some Glow and check" is clipped at the right edge ("and check" then cut), and "Den strength = how strong a den is" is jargon for a nine-year-old.
9. Tablet: not run.

## Top confusions
1. "Glowing den" marker covers the SHOP pill and says "Close"/"Walk to the glowing den" when already in the den.
2. Stall tap unverified (my tool taps missed the billboard).
3. Hint goes stale: Collect keeps filling, nothing says tap Collect again.

## run 15 confusions
- Pill hidden by banner: fixed (touching, not covering).
- Stall has no tap target: appears fixed in structure (pill is the button), tap not confirmed.
- World is a dark void: largely fixed.
- Den marker/name tags/pill cluster: NOT fixed.
- Stale Collect hint: NOT fixed.
