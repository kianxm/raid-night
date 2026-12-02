# first-timer-20: F20 critter models after run-19 fixes. Phone 801x413 touch (Device Simulator ON), fresh memory profile
No src/ or features.json edits. StudioMemoryProfiles set true, cleared after. One egg only (second egg costs 400 Glow, "Need 400 more"; skipped, not cheap).
Screenshots (evidence/): first-timer-20-01-spawn.jpg, -02-reveal-newt.jpg, -03-after-nice.jpg, -04-den-close.jpg, -05-den-normal-cam.jpg, -06-critters-empty-bag.jpg, -07-den-panel-card.jpg

## Observed
- Spawn: "Hatch your free egg" card, big Hatch it! button, nothing cut off. Menu buttons top-left are 60x60 px, Raid 127x60; all at least 44 px. Joystick bottom-left clear.
- Seconds to first reward: about 10 s from joining to the reveal (my first two taps missed because of tap-tool coordinates, not the game).
- Reveal (Common, "Puddle Newt", +1 Glow/s): a real 3D green newt/lizard with blue back spikes, side-on, upright, sharp. Reads as a lizard/dino. Name big, rarity bar, "Nice!" button, all inside the panel.
- Den, close from behind (04): the critter is a green blocky body with blue under-side, face away from camera; sits low at screen bottom edge. Name tag "Puddle Newt / Common" is tiny, dark blue text on dark ground, hard to read.
- Den, normal camera standing 13 studs away (05): a small green blob on a dark pad, tag small. Shape is not recognisable at this distance; only the green colour carries. Critter extents 1.5x2.1x2.9 studs vs ~5 stud avatar. Dim at night on the blue-black ground.
- Not floating, not sideways (pivot up vector 0,1,0, y about 1.3 on the pad).
- Den panel card (07): a small green frog-like icon, "Puddle Newt", COMMON, 1/s. Matches colour of reveal; icon is tiny (~40 px) and reads as frog/turtle head.
- Critters (Bag) panel (06): "Bag 0 Vault 0/1 On spots 1. Your bag is empty. Critters on spots are earning Glow. Open Den to move them." Empty because the new critter went straight to a den spot, so no critter appears in Bag; it showed in Den instead. A child opening Critters to "see my critter" sees nothing.
- Text a nine-year-old may not follow: "Vault 0/1", "On spots 1", "Spots 1/6" with no explanation. Reveal says +1 Glow/s while the Den card says 1/s and the HUD +1 Glow/s: consistent in value.
- Name tags: only one critter, so no clash to test. Tag is far smaller than the "SHOP" sign and low contrast.
- Next step: pill "Tap Collect to add your Glow to your total" was clear; Collect showed 2 waiting right after the reveal and 24 after ~30 s (test clock appears fast).

## Answers
- Can you tell what animal? At the reveal yes (newt/lizard). In the den at normal camera: not really, a green blob. Card icon: frog-ish.
- Reveal matches den and list? Colour and species yes; shape detail is lost at distance.
- Big and bright enough at night on a phone? Reveal yes. Den no: small and dim.
- Name tags clash? Not testable with one critter; the single tag is too small and dark to read at normal camera distance.
- Broken/floating/sideways? No.

## Numbered problems
1. Den critter is too small and dim at the normal camera distance on a phone; reads as a green blob, not a newt.
2. Den name tag text is tiny and low contrast against the dark ground.
3. Critters/Bag panel shows empty for a player whose only critter is on a spot; no critter visible there, so a child looking for it finds nothing.
4. "Vault", "On spots", "Spots 1/6" wording is unexplained for a nine-year-old.
5. Den panel card icon is very small (about 40 px).
6. Not tested: second egg and name-tag overlap of several critters (needed 400 Glow).

critters read clearly: no (clear in the reveal, not in the den at normal camera)
