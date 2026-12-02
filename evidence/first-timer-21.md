# first-timer-21: F20 critter models after run-20 fixes. Phone 801x413 touch (Device Simulator ON), fresh memory profile
No src/ or features.json edits. StudioMemoryProfiles set true, cleared after. Tablet repeat not done (scope for this run was phone).
Screenshots (evidence/): first-timer-21-01-spawn.jpg, -02-reveal-crumb-rat.jpg, -03-after-nice.jpg, -04-den-behind-avatar.jpg, -05-den-side.jpg, -06-den-front-under-hud.jpg

## Observed
- Spawn: "Hatch your free egg" card, large Hatch it! button, nothing cut off. About 10 s to the reveal (first taps missed from tap-tool offset; used the instance path for the button).
- Reveal: Common "Crumb Rat", +3 Glow/s. A real 3D brown mouse in profile, round ears, holding a cookie. Clearly a mouse/rat. Top of its ears touches the COMMON tab at the top of the frame (slight crowding, not cut off).
- Den, standing right behind it (04): the avatar blocks most of the rat. The name tag "Crumb Rat / Common" is white text on a dark plate, readable, but it sits over the yellow SHOP sign so the two overlap.
- Den, side-ish view 7 studs away (05): brown mouse with round ears and a tail, about avatar height, upright, on the pad, not floating or sideways. Dim brown on a blue-black ground, but the silhouette reads as a mouse. Tag readable. No washed-out light seen. The critter sits behind the Den/Critters HUD buttons at the left edge of the screen.
- Den, front view (06): cookie and orange feet visible, but the critter ends up behind the joystick and the tag is half-hidden under the Shop/Den buttons. Camera after navigation pointed that way; a child walking would hit this often because the den is near the left edge.
- Matches reveal: yes, same brown mouse with cookie.
- Neighbour den: there is no stand-in den critter. Dens 2-8 have no Critters folder; only Den1 has one critter. Could not look at neighbour critters. Not tested: several tags overlapping.
- Next step: the "Tap Collect to add your Glow to your total" pill was clear. Collect showed 45 waiting after the reveal and 142 about 40 s later (test clock appears fast).
- Text a nine-year-old may not follow: none new on this path.
- Nothing cut off or too small in the HUD; menu buttons large.

## Answers
- Can you tell what animal in the den at night? Yes, a mouse/rat, from side and back. From directly behind with the avatar in front, no.
- Big and bright enough? Big enough (avatar height). Brightness: dim brown on dark blue, readable but not eye-catching.
- Name tag readable? Yes, white on dark plate; overlaps the SHOP sign from some angles.
- Broken/floating/sideways/washed out? No.

## Numbered problems
1. Tag and critter overlap the SHOP sign, and in the front view they slip under the HUD buttons/joystick at the left edge (screenshots 04, 06).
2. Crumb Rat is dim brown against a dark blue ground; it reads but does not stand out (05).
3. Reveal: rat ears touch the top of the model frame next to the COMMON tab (02), minor.
4. No neighbour/stand-in den with critters exists in this place, so neighbour critters and multi-tag overlap could not be checked.
5. Tablet repeat not done.

critters read clearly: yes
