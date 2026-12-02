# F15 fix list (producer, 2026-12-01)

Collected from the "For F15" lines and the F02/F24 blockers in `BOARD.md`. Each item names its
source evidence. Batches go to the `ui-builder` one at a time; tick an item with the commit hash.

## Batch 1 — layout, panels and the Bag
1. [x] (39f3199) Move the Glow panel out of the top left to under the left stack (note 24). Top left stays clear.
2. [x] (39f3199) The "More" pill covers content in Shop, Den and Odds, and covers To Vault, the den-upgrade row, and the Grapple/Decoy Buy buttons; panels didn't scroll in the simulator. Make every panel scroll at 801×413 and keep the pill off content (`first-timer-04`, `first-timer-06`, `first-timer-10`).
3. [x] (39f3199) The close glyph reads as "%" not X (`first-timer-04`).
4. [x] (39f3199) The Settings gear is reachable only by a pixel tap in the topbar inset (`first-timer-04`).
5. [x] (39f3199) Critters/Bag contradicts itself: "1 owned · Vault 0/1" above "Nothing in your bag" (`first-timer-02`, `-04`). Never label the Bag "safe" (`design/decisions/bag-storage.md`).
6. [x] (39f3199) Den words (spots / pad / Vault) unexplained; "Den strength" unexplained (`first-timer-04`, `-08`).
7. [x] (39f3199) To Bag / To Vault look greyed with no reason (`first-timer-04`).
8. [x] (39f3199) Den: a swap and a move both say "Moved!" (swap → "Swapped!"); "X selected" drops "then tap a spot"; selection border matches Common's white; "UNCOMM" badge cut off; "Can't move it now" sticks after a late confirming push; at 30 critters name/tier labels pile up (`first-timer-06`, `review/05.md` nit 4, `evidence/F05-C-30pads.jpg`).

## Batch 2 — Shop, raids and words
9. [x] (015a225) Shop gear cards have no description; Shop/bar names differ (Smoke bomb/Smoke, Speed coil/Coil, Lockpick/Pick); hide the lockpick in the Shop while it is off in Config; the empty Robux section sits before gear; no hint of the wait for 1.5K–3K gear at +2 Glow/s (`first-timer-10`).
10. [x] (015a225) Raid Log can open over the Shop (`first-timer-10`).
11. [~] (015a225) A Shop egg purchase shows no hatch popup, only a card note; the phone odds chip abbreviates tier names (Com/Unc); "Glow/s" and "bank your Glow" unexplained (`first-timer-05`, F04). (chip Com/Unc abbreviation skipped, see handoff 52)
12. [x] (015a225) Raid result card: says "now in your den" with no pointer to Critters; "A little Glow" label vs a large take; Caught/Left titles mislead; doesn't say revenge is used (`first-timer-08`, `-09`).
13. [x] (015a225) "Steal" chip vs "Grab" goal line; Steal chip against the Odds panel (`first-timer-08`).
14. [x] (015a225) Odds / Buy Egg / Collect panels visible during a raid (`first-timer-09`).
15. [x] (015a225) Report / Replay unexplained in the Raid Log (`first-timer-09`).
16. [x] (015a225) The empty Raid portal gives no next step (`first-timer-04`).

## Batch 3 — hints, onboarding and input
17. [x] (78d08fb) Den hint stays "Hatch your free egg" after a raid; "Walk to the glowing den" hint stays up while managing the den and its Glow (9) disagrees with Buy Egg (10) (`first-timer-06`, `-09`).
18. [x] (78d08fb) Idle wait after the first Collect (~40 s): handled by `Config.Onboarding.buyEggPrice` 50 → 10 (scripter, `handoff/50-scripter.md`); make sure the hint text follows the server price.
19. [x] (78d08fb, e2e03eb: pad gaps closed) PC hotbar keys work for every gear and action; the core loop (move, collect, hatch, place, raid, steal-hold, carry home, open/close every panel) is playable on a gamepad with visible focus/selection; Reduce Motion is honoured on every animation (F15 `done_when`).
20. [x] (78d08fb) Nothing under the thumbstick, jump button or top bar; bottom corners and top left clear at 801×413 (and 667×375 / 844×390 when the owner can pick them).

## Pre-final ui pass (open; one ui-builder pass before the final review)
From F15 (`evidence/F15-D.md`, `review/15.md`) and F02 r5 (`evidence/F02-r5.md`, `evidence/first-timer-12.md`):
21. [x] (98) Bug A: panels stack. Opening a panel closes the one under it, and every panel (Shop, Raid Log, ...) closes when a raid starts, Buy not live in a raid.
22. [ ] Bug C: PC layout in a 801×413 window puts Den/Raid Log buttons, Glow pill and gear button below the screen.
23. [x] (100: seen fixlist-100-A/C, fix 102-ui) Bug B: empty-portal sentence cut at "…and check"; escape card "Find it in Critters" gets a Critters button.
24. [x] (100: seen fixlist-100-F, real server refusal held 4.1 s) Review 15 should-fix 1 (den-upgrade refusal wiped after 0.6 s, `ShopController.luau:453-460`) and its two nits.
25. [x] (100: seen fixlist-100-F) F02: the steal hint says "Hold Steal" but the button reads "Grab / Hold to grab": use one word in both (`first-timer-12`).
26. [x] (100: seen fixlist-100-C) F02: the den marker reads "Glowing den 60" with no unit: show "60 m" or drop the number (`first-timer-12`).
27. [x] (100: fix 102-ui, seen fixlist-100-D) F02: Buy Egg reads "Need 150 more" right after the free hatch, then "10 Glow", then "Need 143 more": show the 10 as the starter deal on the HUD button too (the Shop card already tags it), and say "Glow" in "Need N more Glow".
28. [x] (100: seen fixlist-100-D) F02: after the Raid Log and Lockdown tips every hint vanishes. Keep one next-goal hint after onboarding (Collect when Glow is waiting, Buy Egg when it is affordable, otherwise "Try a raid" pointing at Raid). Copy in Strings; designer checks the wording.
29. [x] (98) F02: the Grab/Lockdown card pushes the Odds chip down and slightly overlaps it at 801×413.

From F24's fresh first-timer run (`evidence/first-timer-13.md`; items 21 and 23 also seen there: Settings left open under the Raid portal, empty-portal text clipped with TextFits false):
30. [x] (98) F24: the red X on Odds, Raid Log, Settings and Raid portal did not respond to tool taps (Den, Shop, Critters X did). Check the hit area / ZIndex of those four close buttons; the playtester confirms with a tap at the X's centre.
31. [x] (98) F24: Den: put the Spot/Vault/Bag legend above (or next to) the "Spots 1/6 · Vault 0/1 · Bag 0" numbers, not at the bottom of the scroll.
32. [x] (98) F24: Raid portal: explain "Den strength" in one short line or drop the label.
33. [x] (100: seen fixlist-100-A) F24: Raid Log (empty): drop the "Report: … Replay: …" footer until rows with those buttons exist, or show it only with rows; it is under 14 px-looking on phone.
34. [x] (100: seen fixlist-100-A) F24: Odds panel: replace the "Com Common, Unc Uncommon, Leg…" abbreviation key with the full names on the panel (the abbreviations are for the small chip only, DECISIONS 2026-12-01) and say "(10% each)" plainly.
35. [x] (98) F24: hatch popup: "+2 Glow/s" gets "every second" or a short "your den earns this" line, as the Shop already does.

36. [x] (G, evidence/fixlist-100-G.md) F25 (first-timer 14 re-test): the Den panel's Rebirth reason line is small print and "new run" is vague; make it readable at 801×413 and say what restarts ("Start your den over with +50% Glow, forever").
37. [x] (G, evidence/fixlist-100-G.md) F25: the confirm card still says "Spots", "Bag" and "Vault" without explanation; reuse the Den panel's legend wording or a short gloss.
38. [x] (G, evidence/fixlist-100-G.md) F25: success banner "Collect Glow and upgrade it, it's faster now!": name the den and say what is faster ("Upgrade your den again. Your critters earn 50% more now"); the banner covers "Spots 1/6" until dismissed, so place it clear of the Den panel's header or close the panel behind it.

## Tester notes
- Phone size for agents: iPhone XR 801×413 only; 667×375 and 844×390 need the owner (`handoff/03-phone-size-recipe.md`).
- Tap offset at 801×413: request x = GUI x + 47.
39. [x] (110: seen fixlist-100-L: button draws at ~11 studs, a real click opened Menu.Shop) F18 (round 3, `handoff/74-ui.md`): the stall's custom Shop button (`ShopPromptButton` billboard, `ShopController.luau`) was drawn and opened Shop in round 2b (`evidence/F18-r2b-prompt.jpg`) but was not drawn ~10 studs from the stall in round 3 (Button AbsolutePosition 0,0, `evidence/F18-r3-stall.jpg`); find why (PromptShown not firing with Style Custom? pill/marker hide logic?) and prove a raw-coordinate tap opens Shop.
40. [ ] (fixlist-100-M: facing-away case fine, marker well below head; toward-den case under SHOP pill NOT RUN, needs keyboard walking) F18: the den marker, when it slides below the SHOP pill, is wide enough to cover the player's head (`evidence/F18-r3-walk.jpg`); narrow it or offset it.
41. [x] (seen fixlist-100-M: jar 680 waiting, hint "Your Glow is ready. Tap Collect again!") F18 / F02 (first-timer 16): Collect climbs to 358 "waiting" while Glow stays 8 and nothing prompts another Collect; the hint should point back to Collect when stored Glow covers the next goal.
42. [ ] F18 (first-timer 16): the ground still reads very dark on a phone; lighten the `ground` template / Baseplate slab one step within the style-bible palette (world-builder; place property, saved place).
43. [x] (98) F19 (first-timer 18): a raid log row's text cuts off its last word ("Roblox took Dusk Mouse and 120" — "Glow" clipped); and the Report card has an odd blank gap before its last line.
44. [x] (98) F19 (playtest A, first-timer 18): opening the Report card hides only the log; another open popup (Egg odds) stays visible behind it. Close or hide other panels when a card opens.
45. [x] (100) code + checks: F19 review 18 nit 1 (scripter, final pass): `AsyncRaid.luau` ~623–629 — move the raider's own-list `SnapshotService.get` read above the "read after the yields" profile read so the comment holds.
46. [x] (98) F20 (first-timer 20): a critter placed straight on a den spot leaves Critters/Bag saying "Your bag is empty"; a child looking for their new critter finds nothing. Show placed critters in Critters too (e.g. an "In your den" section), or point to Den from the empty state.
47. [x] (98) F20 (first-timer 20): "Vault 0/1", "On spots 1", "Spots 1/6" are not plain words for a nine-year-old; reword with the F24 Den legend items.
48. [x] (98) F20 (handoff 84): critter portraits in Bag rows are small (~40 px) and read as silhouettes; a disc shows briefly while the mesh streams in; UI icons don't show mutations.
49. [x] (110: seen fixlist-100-L: tag hidden at 6 studs, SHOP sign clear; no before/after control) (fixlist-100-I FAIL: front-view tag sits on the 3D SHOP sign once within 14 studs; HUD/joystick clear) F20 (first-timer 21): the nearest-critter tag can overlap the 3D SHOP sign; in the default front view the den critter and its tag sit under the left HUD buttons/joystick.
50. [ ] (fixlist-100-I: reveal framing clear on Fuzz Owlet and Sock Moth, a tall-eared species not hatched; dim-brown contrast not run — both fold into the final run) F20 (first-timer 21): dim brown critters don't stand out against the dark ground (goes with item 42's ground lightening); hatch reveal framing lets tall ears touch the COMMON tab (pad the viewport camera fit).
51. [x] (H, evidence/fixlist-100-H.md: start toast one line, how-to shown in the panel, pill goal line "Moon Egg: 20/60" under time left) F23 (first-timer 22): wisps are never introduced where a child looks: the "walk into the glowing wisps" rule and "shards never expire" sit in the event panel's footer after 4+ scrolls. Add a one-time event-start banner ("Haunted Moon is here! Walk into glowing wisps for Moon Shards") and put the wisp line near the top of the panel; consider a short goal line on the pill ("Moon Egg: 40/60").
52. [ ] (fixlist-100-M: toast "+1 Moon Shards" PASS, far visibility PASS; near-spawn FAIL: wisp ring radius 15 at origin, fresh spawn (-102,4,-82), tutorial den (-102,0.7,-22), ~130 studs away) F23 (first-timer 22): wisps are hard to see from a distance on a dark plaza and none spawn near the player's spawn in the first minute; brighten/enlarge the Faint wisp or add a beam/billboard sparkle (world-builder, `ServerStorage.EventAssets`), and confirm a "+N Moon Shards" toast on each pickup. Also: at 20 s spawns × 60 s life only 3 wisps are ever alive, so `maxAlive = 6` never binds (`evidence/F23-A.md`); the designer may shorten `spawnEverySeconds` to 10–12 (Config only) and re-run the EV estimate.
53. [x] (100: seen fixlist-100-I on a Shiny hatch: chip below the viewport, "x1.5 Glow", "Shiny chance: 30%"; Moonlit "x2 Glow" string re-checked in the final run) F23 (first-timer 22): the mutation chip ("Moonlit!") overlaps the critter's head in the hatch popup and isn't explained; the popup shows only the tier odds, not the mutation odds or the Glow bonus. Move the chip below the viewport, add "×2 Glow" and the mutation's odds.
54. [x] (110: seen fixlist-100-L: "a chance of a special look", no {tier} in Menu.Event) (fixlist-100-J FAIL in part: toast clear of title, "Earned today" label and "You got it!" seen; Moon Egg card still says "A normal egg with a bonus look", `src/Client/Hud/Strings.luau` eventEggNote ~line 444; drop the stray {tier} placeholder ~line 447) F23 (first-timer 22): the "+100 Moon Shards" toast covers the event panel title; "Today: 500 of 600" needs a label ("Earned today"). The Mew card says "Sold out" for a player who bought it: say "You got it!"; replace "tier" and "Bonus look" with plain words.
55. [x] (100: seen fixlist-100-J: pill hides while Egg odds or the Event panel is open and returns on close; Shop menu not run, folded into the final run) F23 (playtest E): the Haunted Moon pill draws over the lower-left of the Egg odds panel; hide the pill while any menu screen is open, as the hint does.
56. [x] (98) Review 22 should-fix 2 (client half): `src/Client/Raid/RaidMath.luau:49-57` has no key for the new StartRaid refusal `Busy` (a revenge token whose earlier escape is still settling); add a `refuseRevengeBusy` string, e.g. "Your last revenge is still landing. Try again in a moment."
57. [x] (100: seen fixlist-100-E) Review 13 addendum nit B: cap the notification opt-in card's wait if `RaidHudActive` sticks true (client).
58. [x] (100: seen fixlist-100-E; client-side RaidHudActive stand-in) Review 13 addendum nit C: hide the opt-in card if a new raid starts while it is showing (client).
59. [x] (100: seen fixlist-100-E) (fixlist-100-C side note) The tutorial banner ("Walk to the glowing den") overlaps the raid HUD during a portal raid while onboarding is incomplete; hide the onboarding banner while a raid HUD is active, as the hint does for menus.
60. [x] (110: seen fixlist-100-L: no scroll, both buttons show, legend gone) (fixlist-100-G nit) Rebirth confirm card: the body (252 px) is taller than its window (210 px) at 801×413, so the Vault and Bag legend lines are clipped behind a scroll with no cue. Fit the body (or drop the legend, since the card already glosses each word inline) so nothing is hidden. `src/Client/Controllers/RebirthController.luau`.
61. [x] (110: seen fixlist-100-L: both X 52×52, click at centre closes each panel) (fixlist-100-I side notes; fixlist-100-J: Menu.Event.Close and Hud.OddsPanel.Close X buttons again did not respond to clicks, playtester had to restart Play) Haunted Moon shop: the Buy button sits below the panel fold (playtester had to scroll by script; check there is a visible scroll cue or fit it), and the event panel's Close button did not respond to two clicks (check the hit area, as for the red X items). Also say "×" not "x" in the mutation chip bonus. `src/Client/Controllers/EventController.luau`.
