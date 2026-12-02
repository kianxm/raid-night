# First-timer run 02 (F02: join to first steal)

Setup: Studio play, Device Simulator ON, iPhone XR, ViewportSize 801x413, touch. Server Output confirmed `loaded ... (schema 1, glow 0)` and StudioMemoryProfiles on. Mouse taps only (pixel x = AbsolutePosition.X + 47) plus W/S keys for walking (no thumbstick used). No remotes fired. Tablet size NOT run (not requested, simulator is fixed at this one size).

## Time to first reward
- First reward = "You hatched Puddle Newt!" (free egg). DistributedGameTime read right after the hatch: 20.4 s since play start. That includes server load, one screenshot, one console read, and one execute_luau read before my first tap; each tool call costs me about 2-5 s. The hatch button was on screen and tappable in the very first screenshot, and one tap hatched it. Estimate: about 8-12 s of real player time; upper bound 20 s. Not measured more precisely than that.
- First steal done at DistributedGameTime about 190 s, but about 30 s of that was waiting for Glow (see below) and about 20 s was my failed hold attempt plus tool delays.

## Path played
Hatch it -> Got it -> hint "Tap Collect to bank your Glow" -> Collect (+11 -> 14 Glow) -> hint "Need 36 more Glow" (waited 30 s) -> Collect -> "Tap Buy Egg to get a second critter" -> Buy Egg -> hatched DJ Owl (Rare, +30/s) -> "Walk to the glowing den" -> walked forward -> "Hold Steal to grab it!" -> hold -> "Carry it home to your den!" -> walked back -> "Your first steal! You stole Dusk Mouse! It's in your den."

## Moments where the next step was not obvious
1. Free-egg hint is sensible and on screen at once; no problem. Screens: 01-spawn, 02-hatched.
2. Collect hint (03): the hint says Collect, but Glow stays 0 on the top-left counter until tapped. It is clear enough.
3. "Need 36 more Glow" (04): after the first Collect the child has 14 Glow and must wait about 36 s with nothing to do. The hint stayed "Need 36 more Glow" even after 35 s when Collect showed +35 (green); it never said "Tap Collect again". A child could stand and wait or not know why Buy Egg is greyed. Wasted idle time of about 35 s in the first minute.
4. Buy Egg (05): hint "Tap Buy Egg to get a second critter" appeared only after I collected. OK.
5. "Walk to the glowing den" (07): the marker shows distance "60" and up chevrons, but there is no sense of what "glowing den" is. Nothing tells a child to use the thumbstick (the grey thumbstick at bottom left is just a dim circle). I walked with W; I did not test whether touch dragging works at that position.
6. Steal (08, 09): "Hold Steal to grab it!" then button says "Keep holding" with NO visible progress bar, ring or fill. My first hold attempt (about 15 s, split across tool calls so the mouse state may not have survived) never completed. The second single-call hold of 8 s completed. I cannot tell how long the hold actually needs; a child watching "Keep holding" with no progress has no way of knowing whether it is working. Needs a progress indicator.
7. Carry home (10): the "Your den 45" marker is BEHIND the character (down chevrons) and the camera faces away from it. A child must turn around; the hint says nothing about turning. I walked backwards with S for 3.5 s and it completed. This could stall a child who only pushes the thumbstick forward.
8. The steal completed automatically on arriving home (11). Good. Message "You stole Dusk Mouse! It's in your den." is fine.
9. After the steal, Glow still shows 3 while Collect says +2.6K and rising; nothing tells the child to tap Collect again, and Shop says "Need 147 more Glow" for a 150-Glow egg (16) even though 3.4K is waiting to be collected. Confusing: the number on the HUD (3) disagrees with the Shop's and Collect's message.

## Cut off, overlapping, or too small
- Top-left Glow panel, left button stack, centre hint banner: no overlap with each other at 801x413 in the idle view (01-spawn, 03). The tutorial hint banner (x 176-616) stops before the Glow panel. The Raid/Bag stack is clear of the thumbstick.
- Bag / Den / Shop / Settings panels cover the left button stack partly (13-17): that is expected for a modal, but the Raid log panel (15) runs right up to the jump button on the right (its right edge touches the jump circle) and the "To my den" button is right next to the jump button.
- Den panel (14): the second row of pads is cut off at the bottom (only the tops of two empty slots show). No scroll cue. "Pads 3/6" shows more exist.
- Settings panel (17): GUI has a Toggle button at about y 285 which is not visible; only two sliders fit. Anything below the sliders is cut off with no scroll cue.
- Shop panel (16): only two items visible (Night egg, Den level 1), more clipped below; no scroll cue.
- Small text: odds line "C 55% U 25% R 12% E 6% L 1.8% M 0.2%" in the right-hand chip is about 11 px tall at this size; hard to read, and the letters are not explained (C, U, R, E, L, M). "Den storage 0 / 28.8K" caption is also small.
- Touch targets: every button measured at least 44 px high on the 413 px screen; the left stack buttons are 84x45. No button under 44 px.

## Text a nine-year-old may not follow
- "Den storage 11 / 28.8K" and "Pads 3/6  Vault 0/1  Bag 0" (what is a pad? a vault?).
- "Bag: 3 owned Vault 0/1 / Nothing in your bag" while the Den shows 3 critters on pads: the Bag looks empty and contradicts "3 owned".
- Odds chip letters C/U/R/E/L/M (the hatch popup spells Common/Rare, so the chip is the only place using letters).
- "Raid portal: Dens close to your power" (power is never explained) and "No dens to raid right now" on an empty server: dead end, no hint what to do.
- "+1/s" without a unit word.
- "Need 147 more Glow" in Shop while the HUD holds uncollected Glow.
- Button called "Options" opens a screen titled "Settings".
- "Den level 1" in Shop is unexplained.

## Screenshots (phone size 801x413 render)
All in `/Users/kianmalakooti/Code/raid-night/evidence/`:
- first-timer-02-01-spawn.jpg (hatch prompt at spawn)
- first-timer-02-02-hatched.jpg (first reward)
- first-timer-02-03-collect-hint.jpg
- first-timer-02-04-stale-need-hint.jpg (Collect +35, hint still "Need 36 more Glow")
- first-timer-02-05-buyegg-hint.jpg
- first-timer-02-06-second-hatch.jpg
- first-timer-02-07-walk-to-den.jpg
- first-timer-02-08-steal-hint.jpg
- first-timer-02-09-steal-keep-holding-no-progress.jpg
- first-timer-02-10-carry-home.jpg
- first-timer-02-11-first-steal.jpg
- first-timer-02-12-raid-portal.jpg
- first-timer-02-13-bag.jpg
- first-timer-02-14-den.jpg
- first-timer-02-15-raid-log.jpg
- first-timer-02-16-shop.jpg
- first-timer-02-17-settings.jpg

## Left-stack screens opened once each (all closed)
- Raid: "Pick a den / No dens to raid right now" with Refresh; empty on this server, nothing to do; "close to your power" unclear.
- Bag: "3 owned Vault 0/1 / Nothing in your bag" contradictory.
- Den: "Tap a critter, then a pad", pads row clipped.
- Raid log: "No raids yet", fine.
- Shop: Night egg and Den level 1 shown as unaffordable using the uncollected-Glow-blind balance.
- Options: opens "Settings" with Music 60% and Sound effects 80% sliders; lower content clipped.
Closing: each panel has a Close or X; the X buttons (44 px) are in the top right corner area. All closed fine.

## Console
No new errors seen. Repeated warning in Output: "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type" (3 times, at load).

## Blocked steps
No blocked step. (First steal completed. One 15 s hold attempt did not complete, probably because the mouse-down state was split across tool calls; the retry completed in one call.)

## Not done
Tablet size repeat. Real thumbstick touch walking. Whether a child would find the way back to the den.
