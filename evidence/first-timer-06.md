# first-timer-06: Den panel with 3 critters (partial run)

Setup: iPhone XR sim, ViewportSize 801x413, touch on. Fresh mock profile (StudioMemoryProfiles = true on ServerStorage; never changed, verified true after the run). No Glow was given by script. Studio left in Edit mode. Nothing in the project was changed.

Tooling note: mouse clicks land at requested x minus about 47 and requested y unchanged, in AbsolutePosition space (not 0.94x). To hit a GUI centre (X,Y) request (X+47, Y). `instance_path` moveTo is wrong for buttons on the left or the top edge. Early on this made Den, Shop and Close taps hit the wrong thing, which cost many turns. Mouse scroll wheel did not scroll the Den panel.

## Path to 3 critters (real taps)
- Free egg hatch, Pebble Toad (Common, +2 Glow/s). "Hatch your free egg" card was obvious.
- Collect banked 40, then 60. Buy Egg at 50 gave Moonquill (Uncommon, +7). Waited about 25 s, Buy Egg at 150 gave Static Crab (Rare, +22). Total about 3 minutes. No Glow was given by script.
- The "Collect" chip showed "27 waiting", "400 waiting", then "1.1K waiting", "1.8K waiting". It never banked until tapped, and grows fast.
- Onboarding hint after egg 2 said "Walk to the glowing den 60" with an arrow. It stayed during egg 3 and while the Den panel was open. It competes with the Den task.
- Small mismatch: hint said "9 more Glow", Buy Egg chip said "Need 10 more".

## Step 1: open Den
- Expected: a panel showing my critters. Got: "Your den", status "Tap a critter, then a pad", "Critter spots 3/6  Vault 0/1  Bag 0", 3 cards plus 3 "Empty" cards.
- The first row is fine. Row 2 is cut off by the "More" pill (known).
- Rarity badge on Moonquill reads "UNCOMM", cut off. Wording note: a 9-year-old sees "UNCOMM" as a typo.
- Would a child know what to do next? Mostly. "Tap a critter, then a pad" works, but there are no "pads" on screen, only "Empty" cards.
- Screenshot: evidence/first-timer-06-05-den-open.jpg

## Step 2: move a critter to another spot
- Tapped Pebble Toad. Status changed to "Pebble Toad selected" and the card got a white border. The instruction to tap a pad is gone at that moment, so the child has to remember it. Border is white, the same as Common's own colour, so selected and not selected look almost the same on a Common critter.
- Tapped the empty card. Toad jumped to that spot, status "Moved!". Worked in one try.
- Screenshots: 06-selected, 07-moved.

## Step 3: swap two critters
- Tapped Moonquill then Static Crab. They swapped and the status said "Moved!", the same word as the previous step. With no visible change in the text, a child cannot tell whether the second action registered (swapped vs. nothing). Worked, but feedback is ambiguous.
- Screenshot: 08-swapped.

## Step 4: Vault and take back (NOT REACHED)
- Selected Pebble Toad again (status "Pebble Toad selected"). The To Vault button lives below the cards, under the "More" pill. Mouse scroll did not scroll the panel in the simulator, so I did not reach it. Not verified whether a touch drag scrolls. Take-back also not reached.
- What I can say: with the row-2 cards and To Vault hidden below the fold, a child on this phone must know to press "More" or drag. The "More" pill is the only hint that there is more.
- Screenshot: 09 not taken; last view is 08-swapped (selected state seen in the final capture, not saved).

## Step 5: upgrade (NOT REACHED in the Den)
- No upgrade control seen in the visible part of the Den panel. Shop had "Den level 1, Need 416 more Glow" below the fold, cut by the "More" pill. The Den panel does not point to it.
- Shop screenshot (not saved to a file): Night egg card with odds and "Buy 150 Glow", then "Den level 1" half-hidden.

## Tablet pass
Not done (turn limit).

## Screenshot paths (phone size, all in /Users/kianmalakooti/Code/raid-night/evidence/)
first-timer-06-01-start.jpg, -02-hatched.jpg, -03-placed-collect-hint.jpg, -04-second-hatch.jpg, -05-den-open.jpg, -06-selected.jpg, -07-moved.jpg, -08-swapped.jpg

## Confusing / boring / blocked (ranked by how much it would stop a child)
1. Blocked/likely: To Vault and the Den upgrade are below the fold behind the "More" pill; scrolling was not possible with the mouse wheel in the simulator. Vault, take-back and upgrade were NOT reached. (Needs a real touch-drag check.)
2. Confusing: "Moved!" shows for both move and swap, and a repeat shows identical text. Cannot tell a swap worked.
3. Confusing: after selecting a critter the status drops "then a pad" and only says "X selected". Selected border is white, which hides on Common critters.
4. Confusing: the "Walk to the glowing den" hint stays on screen while the child is trying to manage the den, and the hint's number (9 vs 10 more Glow) disagrees with the chip.
5. Confusing: word "pad" when cards say "Empty" (known), "UNCOMM" is cut off on the badge.
6. Boring/clutter: "Collect: N waiting" grows to 1.8K quickly while the child is in menus, with no cap or nudge visible.
