# First-timer 14: F25 Rebirth (phone 801x413 touch, tablet not run)

Setup: StudioMemoryProfiles = true, Play, RebirthTestHook "seed" (den level 50, one Legendary "Storm Hare"). Played as a child who never heard of "rebirth". Attribute cleared and Stop afterwards. src/ untouched. No fun judgement made.

Screens (phone): 
- evidence/first-timer-14-01-hud.jpg
- evidence/first-timer-14-02-den-panel.jpg
- evidence/first-timer-14-03-confirm-card.jpg
- evidence/first-timer-14-04-reborn-banner.jpg
- evidence/first-timer-14-05-after-rebirth-den.jpg

## Verdict: button and card read clearly: NO (card mostly yes, button no)

## Observed
1. Den panel: a full-width orange button labelled only "Rebirth" sits at the top, above "Tap a critter, then tap a spot". It is the most eye-catching thing on the panel. Nothing beside it says why you would want it (no "x1.5 Glow" hint). Its Title label is the only text (TextSize 8, scaled).
2. Confirm card: sections "You lose / You keep / You get" in red / green / yellow. Nothing clipped; the title, Close (X) and both buttons are fully visible, not under controls. The card is 3 lines of loss before any gain, so it reads as mostly bad news.
3. "Not now" returns to the Den panel, nothing changed. Clear.
4. "Rebirth now": the big "REBORN!  Glow is now x1.5. +1 Vault slot" banner appears over the Den panel, then the panel shows Spots 1/6, Vault 0/2, Storm Hare kept, 570/s (was 380/s). The Rebirth row is gone. Glow was already 0 so no loss was felt.

## Confusions (exact on-screen text)
1. Button "Rebirth": the word is unexplained and the button gives no benefit text. A nine-year-old has to tap it to learn what it does.
2. "Glow x1 to x1.5, for good, +1 Vault slot": "x1 to x1.5" is not obviously "your income goes up by half"; "for good" is odd phrasing; "Vault slot" is not explained on the card (it is only explained in the Den panel footer: "Vault: raiders can't take it, earns half Glow", which is below the fold behind "More").
3. "Spots back to 6; critters on lost spots go to your Bag": "Spots" and "Bag" are jargon on this card; "lost spots" sounds like a punishment. Also the Den panel said "Spots 1/30" before, so "back to 6" is a surprising drop.
4. "All your Glow, and Glow stored in your den" / "Den level goes back to 1": the first line of "You lose" is the scary part. "goes back to 1" plus "All your Glow" can feel like losing everything; the "You keep" line is a single short line and easy to miss.
5. After rebirth: no screen says "den level is now 1". The only evidence is Spots 1/6; the den level is not shown on the HUD or the Den panel, so "what do I do next" is not told. The banner gives no next step.
6. Banner "REBORN!" overlaps the top of the Den panel (covers the Rebirth row area and the first row of spots) for about 2 seconds; it is dismissed by itself, no tap needed. Minor.
7. Den panel on phone: the panel covers the right-hand HUD (Odds, Buy Egg, Collect) partly; the bottom row of spots is cut by "More" and the list scrolls. The Rebirth button is full width and over 44 px tall, so it is not too small. Close X is 44x44 and clear of the controls.

## Would scare a child off
- "You lose" is listed first, in red, with "All your Glow" at the top; "Rebirth" in a big orange button has no friendly framing. Mild risk: a child could back out with "Not now" without learning the reward.

## Tablet
Not run in this pass (the brief asked only for the phone-size run).

## Re-test (after handoff 63 Round 1), phone 801x413, fresh child, same seeding
Screens: first-timer-14-06-retest-den-row.jpg, -07-retest-card.jpg, -08-retest-banner.jpg

### Verdict: button and card read clearly: YES (button still small-print benefit; two wording nits)

Observed
- Den row: button "Rebirth" now has a gold line under it, "Start a new run with +50% Glow, forever". It answers "why", in small text (about the size of the "Tap a critter" line).
- Card order: "You keep" (green), "You get" (yellow), "Starts over" (red). Nothing clipped, no overlap with the X or the buttons; the card has spare room at the bottom. Not now returned to the Den panel unchanged; Rebirth now worked.
- Banner "REBORN!" with "Glow is now x1.5. Your den is level 1 again. Collect Glow and upgrade it, it's faster now!" and "Tap to close". It is readable, starts at about x=385 of 1208 so it is clear of the left menu stack (ends about x=340). It does cover the middle of the Den panel (spots, Spots/Vault line), but nothing on the left stack or the Close X.

Remaining confusions
1. "Start a new run with +50% Glow, forever": "new run" is vague, and it is the only hint that the den resets; a child may not expect "Starts over" until the card.
2. "Den level back to 1 (6 spots). Critters that don't fit wait in your Bag": "spots" and "Bag" still need prior knowledge; a Den-panel footer explains them only below the fold.
3. "+1 Vault slot (raiders can't take Vault critters)": fine, but "Vault" is still new at this point.
4. "Collect Glow and upgrade it, it's faster now!": "it" is ambiguous (den or Glow), and "faster now" does not say what is faster. Minor.
5. The banner sits over the Den panel, so the child cannot see Spots 1/6 until it is dismissed (tap or 6 s). Minor.
The scare risk is lower: "You keep" is now first.
