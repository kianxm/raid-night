# First-timer run 03 (after F24 restyle)
Setup: Play, Device Simulator ON (iPhone XR), 801x413 touch, fresh mock profile (glow 0), no GDD or code read. Taps via user_mouse_input instance_path (raw pixel taps on Hatch did nothing; tool limitation). Walking with W/S keys, no thumbstick.
Stopped at turn limit: only the onboarding path was played. Tablet size NOT run.

## Seconds to first hatch
Hatch card with "Hatch it!" was on screen in the very first screenshot (about 6 s after Play). Game time at the tap was 24 s, but 18 s of that was my failed pixel taps and tool calls. Estimate for a real child: 6-10 s. Not measured more precisely.

## Path played
Hatch it (Puddle Newt, Common) -> Nice -> hint "Your Glow Jar is filling up. Hang on a few seconds" -> Collect -> "Wait a few seconds for 37 more Glow, then tap Collect" (about 40 s idle, +1 Glow/s) -> "Your Glow is ready. Tap Collect again!" -> Collect (61) -> "Tap Buy Egg to get a second critter" -> Buy Egg (Nimbus Lamb, Uncommon, "Egg odds: Uncommon 25%") -> "Walk to the glowing den" (marker "Glowing den 60") -> "Hold Steal to grab it!" -> hold -> "Carry it home to your den!" (marker "Your den / Turn around") -> auto-complete on arrival: toast, "FIRST STEAL!" ribbon, "Dusk Mouse is in your den +1 Glow/s" -> Collect (HUD 1.2K) -> tip "Raids on your den show up in the Raid Log. Tap Revenge to get even." [Got it]. New "Lockdown" button appeared top right with no explanation.

## Moments where the next step was not obvious
1. About 40 s of idle waiting after the first Collect. The hint now explains it, but there is still nothing to do (not fixed, only explained).
2. Steal hold: first hold got stuck at "Keep holding 0.0s" and never advanced or reset through 6 tries (mouse-up was lost between tool calls; it recovered only after I walked away and back). Probably a tool artifact, but a real touch that gets cancelled could do the same. A single 5 s hold worked. Needs about 4-5 s; the label said "0.0s" the whole time.
3. "Lockdown" button appears after the steal with no hint (not tapped).
4. Raid Log tip says "Revenge" but a new player has no raid yet.
5. Shop, Critters, Den, Raid, Raid Log, Settings and Odds panels: taps via the tool did not open them after the steal (see Screens). I cannot say whether a child's finger would.

## Cut off, overlapping, too small
- Left stack, Glow counter, thumbstick, jump button: clear in every shot. Steal button sits top right above Odds, clear of controls.
- "FIRST STEAL!" ribbon (transient, ~3 s) now clear of the left stack but covers the Odds chip, top of Buy Egg and Collect on the right (shot 12).
- Buy Egg price icon no longer overlaps the digits ("150 Glow" reads fine).
- Odds chip text (C 55% U 25% ...) is small but legible; letters C/U/R/E/L/M are still unexplained on the chip (the hatch popup spells them out).
- Collect sub-label "0 waiting" is tight against the progress bar but readable.

## Text a nine-year-old may not follow
- "Glow Jar" in hints versus "Collect" on the button: two names for one thing.
- "Lockdown", "Revenge", "Raid Log" unexplained at this point.
- "+10 Glow/s" and "waiting" need no explanation by now; fine.
- Odds chip letters (above).

## Screens (yes/no reads clearly)
- Spawn / free-egg card: yes (01).
- Hatch popup (free and paid): yes; portraits now have a face and colour; shows odds line (02, 07).
- HUD with hints: yes (03-06, 08, 09, 11).
- First-steal celebration: yes, except right-side overlap (12).
- Shop, Critters/Bag, Den, Settings, Raid portal, Raid log panel, Odds panel: NOT SEEN. Taps through the tool did not open them (13-14 show the HUD after two Shop taps). Not judged.

## First-timer-02 complaints
1. Hatch button / spawn prompt on screen at once: was fine, still fine.
2. Stale "Need 36 more Glow" hint: FIXED ("Tap Collect again!").
3. HUD Glow disagrees with Collect/Shop (3 vs +2.6K waiting): FIXED for the first Collect (counter went 13 -> 61, 11 -> 1.2K after collect); Shop affordability not checked.
4. No steal progress indicator: FIXED (bar plus "Keep holding 0.0s" counter), but see stuck state above.
5. Carry-home marker behind the character with no instruction: FIXED ("Your den / Turn around").
6. "Walk to the glowing den" unclear: PARTLY (marker now says "Glowing den"; still no thumbstick hint).
7. Idle 35 s wait: NOT FIXED (still about 40 s), but explained.
8. Odds chip letters C/U/R/E/L/M: NOT FIXED.
9. Blank portrait on hatch: FIXED (face and colour; not checked on every rarity).
10. Den/Shop/Settings panels clipped, Raid log touching jump button, "Options" vs "Settings", Bag "3 owned / empty", portal empty-state, "pad"/"vault" wording, Den level 1: NOT SEEN, not checked.
11. 3x ContentId warning in console: NOT FIXED (same 3 warnings at load, no other errors).

## Screenshots (evidence/)
first-timer-03-01-spawn.jpg, -02-hatched, -03-jar-filling-hint, -04-wait-37-glow-hint, -05-collect-again-hint, -06-buyegg-hint, -07-second-hatch, -08-walk-to-den, -09-steal-button-shown, -10-steal-stuck-keep-holding-0s, -11-carrying-turn-around, -12-first-steal, -13-raidlog-tip-after-collect, -14-shop-tap-did-not-open (all .jpg).
