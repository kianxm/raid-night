# first-timer-07: raid portal and one async raid (F08), phone 801x413 touch

Setup: fresh mock profile (StudioMemoryProfiles true, kept). ServerStorage StudioAsyncRaids set true inside the playtest only, cleared after. Only server poking: MatchmakingTestHook "seed" (den -1000101 power 60 plus -1000102 power 1000 with a revenge token on me; hook cannot seed just one). No temp Script created. I cannot judge fun; these are observations. Tablet pass: not reached (wrap-up order). Tap offset: request x = GUI x + 47.
Screenshots (all under evidence/): first-timer-07-01-start.jpg, -02-hatched.jpg, -03-portal.jpg, -04-inside-pocket.jpg, -05-critter-glow-seen.jpg, -06-left-the-raid.jpg, -07-lost-steering.jpg, -07b-at-pad-no-prompt-visible.jpg, -08-grabbed.jpg, -09-escaped-result.jpg.

## Timeline (approximate; I could not use a stopwatch, tool turns stand in)
- Start: big "Hatch your free egg" card, one tap on "Hatch it!" gave Sock Moth (+2 Glow/s). First reward about 2 taps from start. The Raid button (big orange, top left) was visible and tempting during this, but the egg card covers the centre.
- Raid tap: portal opened in about 1 tap. List of 2 cards. Raid tap: in the pocket about 3 s later.
- Got the critter after many steps (see problems). Result "+9225 Glow" after walking to the gate.

## Step by step
1. Find portal: easy. "Raid" orange button, top of the left stack. But after hatching the stale hint "Tap Collect to bank your Glow" (with a pointing arrow) stays on screen the whole time, even inside the raid.
2. Portal list: "RAID PORTAL / Pick a den / Dens close to your power". Cards show "Test -1000102", "Power 1K", "Small stash". A 9-year-old will not know what "Power 60" means or what "Small stash" means (small compared to what? it is a Glow amount, not a critter count). Does not say how many critters you can take, how long you have, or that you can lose nothing.
   - The "Revenge" pill sits on top of the "Power 1K" text and cuts it ("Powe"). Known-ish layout clipping.
   - Close button glyph is a red square with a "%" like mark, not an X (known).
   - The panel leaves a big empty right half and the old egg card shows behind it with a gold border (two panels stacked).
   - The Revenge card is for a den I never raided: seed artefact, not judged.
3. Inside the raid: the world turns to a black void with stars. Only text: "1 critters inside", a small arrow box "Gate 12m". Nothing says what to do. The critter is a glowing orb about 48 studs away, not in view at spawn. A child sees only a dark floor.
   - The raid timer (2:50) exists but is hidden: the onboarding hint pill (199..599 x, y 8..50) sits on top of the timer (340..460, y 8..52). Confirmed by element positions. A child does not know there is a countdown.
   - Gate arrow shows odd glyphs ("L", a bent shape, a check mark) instead of an obvious arrow; they look like letters.
4. Steering: the dynamic thumbstick moved me relative to a camera that did not stay behind me. My first two walks overshot; one ended the raid: "You left the raid / Got to 54m from gate | Time left 2:13", no critter. I do not know exactly what ended it (Output only says "ended: Left"); I had walked far from the pad. A child cannot tell what they did wrong. "54m from gate" is jargon. Raid again dismissed the card but put me back in my own den, a second Raid tap was needed.
5. Grab: this is the biggest problem. Standing on the pad (distance 0 to 3 studs) no Grab button, "Hold" Steal chip or prompt was visible in screenshots, for 15+ seconds. The Steal chip in the HUD (Hud.Actions.Steal) stayed hidden because the client waits for a prompt named "StealPrompt" but the pocket pad prompt is named "ProximityPrompt" (src/Server/Raid/Pocket.luau ~line 144; StealController.luau line 26). I only got the critter by blindly holding a tap on the orb for 1.5 s, which worked (default prompt, ActionText "Grab"). A child would likely not find it. Not verified that the default prompt box renders on a real phone; it did not appear in Studio screenshots.
6. Carrying: label "Dusk Mouse (Common)" is drawn partly behind the "1 critters inside" pill, so "(Common)" is clipped. No message says "Now run to the gate".
7. Way out: used navigation to the gate (not walked by hand, so how a child finds the gate by thumbstick is not observed beyond the arrow). Result card appeared: "Escaped with Dusk Mouse!" with "+9225 Glow" and "Back to my den". The title line is half hidden behind the stale onboarding hint pill.
8. Understanding what I got: the result says the critter name and Glow. "+9225 Glow" is far bigger than the "Small stash" label on the card and than my own 2 Glow/s; likely the seeded test den accrued a lot (the profile is old), but to the child the label was misleading. The result does not say where the critter went (Den or Critters bag), the Bag/Den text contradiction is known. No cue to look at Critters. Collect chip still says "374 waiting" while the hint says "Tap Collect": the game now has two competing goals.

## Clipped / overlapping / small
- Revenge pill over "Power" text on portal card (clipped).
- Onboarding hint pill covers raid timer and the raid result title.
- "Dusk Mouse (Common)" partly behind "1 critters inside".
- Raid HUD text sizes read as small at 801x413 (Gate 12m, 1 critters inside).
- Known on board, brief: close glyph, "More" pill, Bag contradiction.

## Not reached
Tablet size pass; touching the Raid Log after the raid; revenge raid.

Verdict: a new player probably cannot raid without help (grab step invisible, timer hidden, no instruction inside the pocket).
