# First-timer 01 (F02), phone size, empty data

Setup: iPhone XR simulator, ViewportSize 801x413, touch. ServerStorage StudioMemoryProfiles = true.
Server Output: `[DataService] loaded 11086525754 (schema 1, glow 0)` (mock profile).
I did not read GDD, source or earlier evidence. State was read with execute_luau only for timing and den positions.
Tooling note: user_mouse_input with pixel x,y did NOT register taps (tried 448,247 and 676,373 on "Hatch it!";
screenshot 01b). Taps by instance_path worked. Those two failed pixel taps cost me about 15 s that a real child would not lose.

## Seconds to first reward
- Free-egg card with a big "Hatch it!" button was already on screen in my first screenshot, about 3 s of server time after spawn (server clock 9.0 s was read after that screenshot; screenshot file time puts it near t=3 s).
- Hatch happened around server t = 24 s; reward popup ("You hatched Button Beetle!", +3/s) was in the screenshot at t = 26 s.
- Of those ~24 s, about 21 s is my tool delay and the two failed pixel taps. The game showed a tappable reward 3 s after join; a child tapping at once would be rewarded in roughly 3-5 s (estimate, not measured).
- First Glow banked: Collect tap, glow 0 -> 54, about 10 s after the hatch (tool delay each call ~4-6 s).
- Whole first steal (hatch, collect, buy egg, walk, steal, carry home, "Your first steal!"): server t = ~95 s, tool-paced.

## Steps I did, from what the screen said
1. "Hatch your free egg / Odds: Common 100% / Hatch it!" tap -> Button Beetle popup -> "Got it".
2. Banner "Tap Collect to bank your Glow" -> Collect. Glow 54.
3. Banner "Tap Buy Egg to get a second critter" -> Buy Egg (50 Glow) -> Moonquill.
4. Banner "Walk to the glowing den and hold Steal to grab" + pointer "Glowing den 60 studs" -> walked (character_navigation) -> Steal button appeared at 5 studs -> held 1 s -> "Carry it home to your den!" + "Your den 35 studs" pointer.
5. Walked home -> "Your first steal!  You stole Dusk Mouse! It's in your den." Tutorial steal completed.
6. Then tip "Raids on your den show up in the Raid Log. Tap Revenge to get even." with "Got it".

## Moments the next step was not obvious
- 5 s: the "Glowing den" pointer arrow "<" pointed LEFT while the den (read from state: straight ahead, z -22 vs me -82) was ahead in the camera. Later "Your den >" pointed RIGHT while my den was behind me (z -64, I was at -26). I walked using coordinates, not the arrow, so I cannot say how long a child would be lost; the arrows did not match the camera view on this spawn (the camera appears to face a different way than the den). Distance in studs did count down correctly (60, 10, 5).
- ~3 s: "hold Steal" is in the banner but there is no Steal button on screen until you are within about 5 studs. A child reads "hold Steal" and looks for a button that is not there for the whole 60-stud walk.
- Popup button reads "Got it" but is the Place button; after it, the critter just appears (fine, no confusion).
- After "Your first steal!" the Raid-log tip card appeared. "Got it" on it did not respond to my tap (3 tries, by instance path, down/up) and the tip stayed up. Raid and Options strip buttons also did not open anything while it was up (taps on Collect did work). I cannot tell whether this is a real game block or my input tool; see Blocked.
- Idle at end: nothing tells a new player what to do next after the steal except the Raid-log tip (which I could not dismiss).

## Buttons cut off, overlapped or too small (801x413)
- Nothing cut off. Left stack (Raid, Bag, Raid log, Den, Shop, Options) is 84x45 each, text readable. It sits right above the thumbstick (thumbstick centre ~ y 321 of 413; the Shop/Options row ends ~y 257), no overlap seen but gap is small (~40 px).
- Jump button bottom right (70x70) and Collect (130x44) do not overlap; Collect bottom edge ~y 255, jump top ~y 265, gap ~10 px.
- Odds chip ("C 55% U 25% R 12% E 6% L 1.8% M 0.2%", top of right stack) has very small text, about 8-9 px tall in the 1208-px screenshot (roughly 6 px logical). Too small to read for a child. First view shows only "C 100%".
- "Den storage 0 / 0" text under the Glow counter is small (about 10 px logical).
- Banner second line wraps ("grab" alone on a line) and the banner sits right next to the Glow panel with no gap; it does not cover it.
- Floating critter name labels ("Dusk Mouse Common", "Moonquill Uncommon", "Button Beetle Common") overlap each other once three critters are on the pad (screenshots 10-12).
- Hatch popup darkens the left stack and Glow counter but they are visible behind it; top of popup tag ("Free egg: always Common") overlaps the tutorial banner underneath.

## Text a nine-year-old may not follow
- "studs" (distance unit): "60 studs".
- "Den storage 35 / 86.4K" (K, storage, what is it for).
- "Glow", "+3/s" (per second), "C 55% U 25% R 12% E 6% L 1.8% M 0.2%" (single letters for rarities, no legend).
- "Carry it home to your den!" is clear. "Hold Steal to grab" is mostly clear but Steal button is absent.
- "Raids on your den show up in the Raid Log. Tap Revenge to get even." (Raid log / Revenge unexplained at this point).
- "Free egg: always Common" ok.

## Screenshots (phone size 801x413, saved in evidence/)
- first-timer-01-01-spawn.jpg  (free egg card, odds shown)
- first-timer-01-01b-pixel-tap-no-effect.jpg  (tool tap missed)
- first-timer-01-02-hatched.jpg  (first reward popup)
- first-timer-01-03-collect-hint.jpg
- first-timer-01-04-collected-buyegg-hint.jpg
- first-timer-01-05-second-hatch.jpg
- first-timer-01-06-steal-hint-glowing-den.jpg
- first-timer-01-07-walking-no-steal-button-yet.jpg
- first-timer-01-08-steal-button-5studs.jpg
- first-timer-01-09-carrying-home.jpg
- first-timer-01-10-first-steal-done.jpg
- first-timer-01-11-raidlog-tip-raid-tap-did-nothing.jpg
- first-timer-01-12-tip-stuck-options-no-open.jpg
Not seen: Raid portal, Options, Bag, Den, Shop, Raid log screens (taps did not open them while the tip card was up).

## Blocked steps
- Could not dismiss the "Raids on your den..." tip ("Got it" unresponsive to tool taps) and could not open Raid, Options (and so did not see those screens). Cause unknown: game bug or input tool limit. Core F02 path (hatch, collect, buy, steal, carry home, first-steal message) completed with no blocked step.
- PC-size repeat not done (turn limit).
