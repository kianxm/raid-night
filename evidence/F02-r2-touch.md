# F02 round 2, touch (Device Simulator ON, iPhone XR), scenarios 1 and 2
Lune: 669 passed, 0 failed. Main synced by Rojo (commit 707dcb9). StudioMemoryProfiles = true; server: `[DataService] loaded 11086525754 (schema 1, glow 0)`. Studio player id is 11086525754 (not a test id; memory-only, nothing saved).
Client: ViewportSize 801x413, TouchEnabled true. Screenshots are 1208x558 renders of that viewport.
Timing: temporary server Script ZZ_TimingProbe (os.clock at CharacterAdded; polled DataService profile every 0.05 s for critter count, onboarding step, glow). Deleted afterwards.

## Server-clock timeline (seconds from CharacterAdded = 3503.61)
- profile loaded / critters 0, step 0: +0.25
- free egg HATCHED (critters 1, onboarding step 2 = placed, auto-placed): +3.74 s  (3507.35)
- collect tapped (step 3, glow 60): +23.67 s (3527.28)
- Buy Egg tapped (critters 2, step 4, glow 10): +28.29 s (3531.90)
- guided steal grabbed: not logged by probe; between +28.3 and ~+60 s (server log `[TutorialDen] ... grabbed the tutorial dusk_mouse`)
- critter home (critters 3, step 5): +89.97 s (3593.58)

Tool latency: the hatch tap was the first tool call after start_stop_play returned, so spawn to hatch 3.74 s is almost all tool round trip (start returns, then one mouse call). A person reading the card then tapping would be about the same or slower; no server delay (hatch is instant on the server). Per action tool cost was roughly 2-6 s (mouse_input ~1-3 s, plus screenshot/console calls between steps). The 20 s between hatch and collect, and the 60 s walk-home gap, are tool latency (navigation tool blocks until arrival, speed 2x; walk is about 60 studs out, 40 back).
Scenario 1 result: hatch at 3.74 s after spawn, under 10 s. Output clean (see errors).

## Steps, as acted
All taps were user_mouse_input moveTo the button (instance_path, so the pointer goes to the button's on-screen centre) then click; holds used mouseButtonDown, wait, mouseButtonUp.
1. Free egg card "Hatch your free egg" / "Odds: Common 100%" / "Hatch it!" on screen at first capture. Tap worked. touch-0, touch-1.
2. Hatch popup "You hatched Fuzz Owlet!" with a button labelled "Got it" (instance is named Place). Tap closes. Auto-placed; hint is now "Tap Collect to bank your Glow" (touch-2). OK.
3. Tap Collect: glow 0 to 60. Hint "Tap Buy Egg to get a second critter"; Buy Egg shows "50 Glow" (touch-3). OK.
4. Tap Buy Egg: Snooze Bat hatched, glow 10 (touch-4). Close popup.
5. Hint "Walk to the glowing den and hold Steal to grab" wraps to two lines; marker pinned left "< Glowing den 60 studs" (touch-5). Walked there (character_navigation).
6. At the tutorial den (0 studs): hint still says "hold Steal" but NO Steal prompt/button is visible anywhere on screen (touch-6). The ProximityPrompts ScreenGui does hold a billboard (Adornee Pad, 160x72, ActionText "Steal", key label "F", enabled) but nothing is drawn in the capture. My mouse down/hold on that billboard TextButton (instance_path resolved to a 0,0 position) did nothing. A hold of the F key (keyboard, 1.7 s) grabbed it. So the grab on touch was NOT achieved by touch; I cannot say a real finger can reach the prompt. See "Blocked?".
7. Carrying: hint "Carry it home to your den!", pill "Carrying Dusk Mouse (Common)", marker pinned right "Your den > 40 studs" (touch-7). Walked home.
8. Home: hint "Your first steal!", toast "You stole Dusk Mouse! It's in your den." (touch-8). Server: `[TutorialDen] kiddiequake carried the tutorial critter home: granted`.
9. Raid-log tip banner "Raids on your den show up in the Raid Log. Tap Revenge to get even." with "Got it" (touch-9). Tapped Got it; step stayed 5 in the probe within 0.6 s (not examined further).

## Moments the next step was not obvious from the screen alone
1. Steal on touch: hint says "hold Steal" but the screen shows no Steal control at the den (see above). Biggest one.
2. Buy Egg button shows "150 Glow" (during hatch popup, after buying, in steal step) but the hint says 50 and the first buy cost 50. Price label flips 150/50/150; cosmetic, but a little confusing.
3. Hint during the collect step: Collect "+0" at first, so tapping straight away collects 0; it needs a few seconds of Glow (it was +47 when I tapped, so fine).
4. The steal hint wraps to two lines at this width (still fits).
5. World nameplates of the three critters on the den overlap each other ("Dusk Mouse", "Snooze Bat", "Fuzz Owlet" text smeared together in touch-9) when viewed from behind.
6. Hatch popup main button reads "Got it" while instance is "Place": fine to the player, noted only.

## Layout (801x413)
- Left stack (Raid, Bag / Raid log, Den / Shop, Options) clear of Glow panel and thumbstick; no overlap. Glow panel top-left still (known decision).
- Hint banner between Glow panel and right column; no collisions; hint hidden under free-egg card as designed.
- Right column (Lockdown, odds chip, Buy Egg, Collect) clear of the jump button.
- Odds chip text is tiny ("C 55% U 25% R 12% E 6% L 1.8% M 0.2%").
- Lockdown button is visible during onboarding (not part of the first steps; cluttering a first-timer's column).

## Errors
Client/server Output: only 3x `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (known). One `AssistantCommand:4: invalid argument #2 to 'insert'` was my own bad inspection snippet, not the game.

## Blocked?
Touch: the grab step could not be performed by touch in this harness (prompt not visible, tap landed on nothing); only the keyboard F hold worked. Not proven blocked for a real finger, not proven reachable either. All other steps were done by on-screen taps.
