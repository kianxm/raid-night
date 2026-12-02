# F24 AFTER (playtest run A, partial; no verdict flip, passes untouched)
2026-12-01, main, Lune 680 passed. Touch: Device Simulator, ViewportSize 801x413, TouchEnabled true. PC: simulator off, 1455x854, TouchEnabled false. Mock profile (StudioMemoryProfiles). Rojo synced by stop/wait/start.
Opening: touch Shop, Critters, Den, Raid log, Raid portal, egg odds chip opened by real pixel taps (Shop/Bag/Den populated). Settings gear could not be tapped (its AbsolutePosition y = -56, outside tappable area for my mouse tool), so Settings opened with Visible=true. Odds panel closed with Visible=false. PC panels all opened with Visible=true (Shop shows unpopulated rows, tap mapping failed at PC size).

## Step 1 touch shots (evidence/F24-after-touch-<name>.jpg)
hud, freeegg-card (same frame as hud), shop, bag, den, settings, raid-log, raid-portal, egg-odds-panel. All taken.

## Step 2 text scan (visible Text*, TextScaled: UITextSizeConstraint.MinTextSize, else TextSize; plus TextFits). Note: MinTextSize is not a property of TextLabel, it is on UITextSizeConstraint.
| Screen | checked | Bad |
| HUD + free-egg | 16 | none |
| Shop | 41 | none |
| Critters | 19 | none |
| Den | 28 | none |
| Settings | 24 | none |
| Raid log | 20 | none |
| Raid portal | 21 | none |
| Egg odds panel | 36 | 5 x TextFits=false: Hud.OddsPanel.ScrollingFrame.OddsBody.{Uncommon,Rare,Epic,Legendary,Mythic}.Frame.TextLabel text "Not in eggs yet" (min 14, truncated to "Not in eggs") |
Not scanned: hatch popup, first steal, Reduce Motion on.

## Step 3 done_when
- Left stack icon-over-label, Glow counter directly under: PASS (touch-hud).
- Chunky outlined buttons, white stroked text: PASS on HUD, menu, panels.
- Panels ribbon title + red X: PASS Shop, Critters, Den, Settings, egg odds, Raid log, Raid portal. Raid portal X floats outside the panel's top-right (touch-raid-portal) and Raid log shows ribbon "Raid Log" plus a second "Raid log" heading.
- Scroll cue ("More" pill): PASS Shop, Den, Settings, odds panel at touch; none on PC (content fits, fine).
- Bottom corners and top left clear: FAIL. Raid log and Raid portal panels cover the left stack and Glow counter (touch-raid-log, touch-raid-portal). Shop/Den/Critters/Settings keep the stack visible. Bottom-left has the thumbstick only; bottom right Jump.
- Other visual issues: "Collect / 0 waiting" sub-label clipped by the progress bar on the Collect button (touch-hud and pc-hud); PC Buy Egg and Collect labels overlap the icon; PC HUD "Common 100%" odds chip text small (about 10 px, not in scan since not run at PC).
- Min text 14 at 801x413: FAIL (5 odds labels above).

## Step 4 PC shots (screenshots only, evidence/F24-after-pc-<name>.jpg)
hud, shop (unpopulated), den, bag (unpopulated), settings, egg-panel (title "Night egg"). Not run: pc raid-log, pc raid-portal.

## Step 5 Output
Server and client: no game errors. Only noise: 3x "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type". One error from my own scan script ("MinTextSize is not a valid member of TextLabel ... GlowPill.Number"); not a game bug. PC-run console not re-read.

# Run B (playtest, 801x413 touch, Device Simulator ON, TouchEnabled true)
2026-12-01, main clean, Lune 680 passed. Studio stopped, Device Simulator turned ON, StudioMemoryProfiles=true set in Edit, started fresh (mock profile "loaded 11086525754 (schema 1, glow 0)", free egg available). Real player id, not a -1,000,000 test id; memory profile, nothing saved. Panels tapped via user_mouse_input (instance_path works; raw pixel taps on the hatch/Raid buttons did nothing, a tool mapping issue). Screenshots: evidence/F24-after-touch-B-<name>.jpg.

## 1 Raid log / Raid portal / scans: PASS
- raid-log (touch-B-raid-log): panel sits right of the left stack; Raid, Shop, Critters, Den, Raid Log buttons and the Glow counter (0, +0 Glow/s) fully visible. Single "Raid Log" ribbon, X inside corner. (Den panel was still open behind it from my earlier tap; panels can stack.)
- raid-portal (touch-B-raid-portal): same, left stack and Glow counter clear; Refresh and X inside panel.
- Scan (visible Text, MinTextSize or TextSize >=14, TextFits): HUD 11, Menu 17, Raid log 3, Raid portal 5, Egg odds panel 28, all 0 bad.
- Observation: portal X tap via instance_path did not close it and the odds chip opened behind it (touch-B... shot not saved); portal was hidden by script.

## 2 Free egg hatch: PASS with notes
- touch-B-freeegg-modal: card "Hatch your free egg", "Odds: Common 100%" in the card, Hatch it!. Left stack clear.
- touch-B-hatch-mid: egg wobbling in popup, no text yet.
- touch-B-hatch-rest: COMMON ribbon, "Crumb Rat", +3 Glow/s, line "Free egg: always Common" (odds statement for that roll), Nice! button. Critter portrait is a blank white circle (no art).
- touch-B-hatch-paid-rest (second, paid egg): "Egg odds: Common 55%".
- Scan popup: 5 checked, 0 bad.
- Other: Buy Egg label "50 Glow" has the Glow icon overlapping the first digit (reads "60 Glow"/"'50"); see touch-B-hud-after-hatch, touch-B-collect.

## 3 First (tutorial) steal: PASS, card scan not run
- touch-B-steal-hold: Steal button "Keep holding 0.5s" with bar, plus bottom bar "Keep holding" filling. Held 3.5 s: server "[TutorialDen] grabbed the tutorial dusk_mouse", "Carrying Dusk Mouse (Common)" + "Carry it home" hint.
- touch-B-first-steal-card: ribbon "FIRST STEAL!" spans full width and covers Raid, Shop, Critters buttons and the top of the toast ("You stole Dusk Mouse! It's in your den." clipped to its first line); card "Dusk Mouse is in your den +1 Glow/s". Transient, but it covers the left stack during the moment.
- Text scan of the FirstSteal card: NOT RUN (card had faded before the scan call; later scan shows FirstSteal 0 visible).
- Server: "carried the tutorial critter home: granted".

## 4 Collect Glow: PASS with notes
- Tapped Collect with 66 waiting: counter went 0 -> 52 (captured mid count) -> 66 (touch-B-collect, next frame). Blue pellets fly from the character. A "+66" float shows but it is dark text drawn over the Buy Egg label, hard to read.
- Collect then reads "0 waiting" and refills.

## 5 Output
Server and client: no errors. Only 3x "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type" (known noise). No client-side errors in console.

## Not run
Raid log / portal with rows (needs seeded raids), Reduce Motion, break tests (remote fuzz) not part of this run, two-client.
Verdict for run B: touch layout items from run A now fixed (log/portal clear, odds labels fit, no text <14 in scanned screens). Remaining visual defects: first-steal ribbon covers the left stack, Buy Egg price icon overlaps digit, +N float low contrast over Buy Egg. passes NOT flipped.

# Run C (playtest, 801x413 touch, Device Simulator ON, TouchEnabled true)
2026-12-01, main clean, Lune 680 passed. Fresh mock profile (StudioMemoryProfiles attribute true; real player id 11086525754, memory only, nothing saved). Studio restarted once to redo the tutorial. Shots: evidence/F24-after-touch-C-<name>.jpg. passes NOT flipped.
Tool note: user_mouse_input coordinates land at (x-47, y+58) in GUI-space mouse position; instance_path clicks on panel X buttons did not register (odds X, portal X), instance_path clicks on HUD buttons did.

## 1 First steal: PASS (with one overlap note)
- touch-C-first-steal: caught live (3 s moment). Ribbon "FIRST STEAL!" abs x 264-665, y 82-139 (gui space), card x 288-640. Left stack (x < ~170) fully clear. Toast "You stole Dusk Mouse! It's in your den." shows both lines, not clipped, and sits above the ribbon.
- Note: ribbon and card now reach x 640-665 and cover the left part of the right column (Odds chip, Buy Egg and Collect icons). Transient, not the left stack; flag for F15.
- Card text scan (0.4 s after card shown, 3 labels): 'FIRST STEAL!', 'Dusk Mouse is in your den', '+1 Glow/s': all MinTextSize 14, TextFits true, 0 bad. (Screenshot of the first attempt arrived after the 3 s fade; the run was redone.)
- Server: "[TutorialDen] carried the tutorial critter home: granted".

## 2 Raid portal X: PASS by real pixel tap (instance_path tap FAILED)
- touch-C-raid-portal: open, left stack and Glow clear, Refresh and X inside panel.
- instance_path tap on RaidPortal.Portal.Close: portal stayed open. Real pixel tap at the X centre (tool x748 y53 = gui 701,111): portal closed (Visible false). So the X is tappable; instance_path/odds-X misfire is a tool mapping issue.

## 3 Reduce Motion: PASS (observed, limited by capture latency)
- Turned on with the Settings toggle, real pixel tap on "Reduced motion" (panel itself opened by script, gear tap not reachable). touch-C-settings-reduced-on: shows "On". (Theme.reducedMotion() read from execute_luau returned false because it is a separate module copy; the game's own toggle shows On and behaved as reduced.)
- Hatch: touch-C-reduced-hatch-1/-2 (about 1 s apart, screenshot latency was too long for 0.3 s): reveal already at final state, no wobble, same pose and no burst/rays in both. "Egg odds: Uncommon 25%" shown.
- Collect: touch-C-reduced-collect-1: counter already 4.6K (no count-up), "+3.7K" float static at rest, no pellets, no button pop; -2 (after): float gone. Could not catch 0.3 s pairs, so "nothing moves" is from final-state frames plus code audit, not a frame-diff.

## 4 PC size: not run (turns used up). Raid log, Raid portal, HUD after hatch at PC size still outstanding.

## 5 Output
Server and client: no errors. Only the known 3x "ContentId: rbxassetid://203785492 ... Asset type does not match requested type". No client errors.

## Other
- touch-C-hatch: hatch card now has face on a tier-tinted body; Common is pale grey. Buy Egg "50 Glow"/"150 Glow" icon no longer overlaps the digits (touch-C-hatch).
- "+N" float in reduced-collect-1 sits at the right of the column, white and readable, not over Buy Egg.

# Run D (playtest, 801x413 touch, after fix round 3)
2026-12-01, main clean, Lune 680 passed, Device Simulator ON, ViewportSize 801x413 TouchEnabled true. Fresh mock profile (StudioMemoryProfiles true), Studio play restarted once. passes NOT flipped. Shots: evidence/F24-after-touch-D-<name>.jpg (hatch, hint-collect-odds, steal-button).
Method: mouse tool down/up on Hud.Actions.Steal (instance_path) with a client Heartbeat logger of button sub text, centre bar visible and fill. Scripted-by-tool, not a physical touch.

## 1 Steal hold reset: PASS
- Three early releases in one call (0.5 s, 0.4 s, 0.3 s; the third released off the button): each time sub text went "Keep holding 0.5s" -> "Hold" and the centre bar hid at release; each next hold restarted clean at "Keep holding 1.3s", fill 0.01. No stuck "0.0s". Server did not grab.
- Lost release (server hook disabled the pad prompt 0.5 s into a hold, mouse still down 3 s): at the disable the Steal button and bar hid immediately; after re-enable the button read "Hold", bar hidden, no grab, CarryingUid empty.
- Full hold (2.5 s): bar filled 0.01 -> 0.93 over about 1.25 s, then carry attribute = "tutorial" (grab succeeded).
- Caveat: hidden bar Fill keeps its last width (0.6) while the holder is hidden; not visible. The mouse tool's timing between calls is slow (about 1-2 s), so one earlier hold ran long and grabbed; the tests above were redone inside single calls.

## 2 First steal ribbon/card: NOT RUN
Carry-home step not reached (a teleport home dropped the carry as too fast; out of turns).
## 3 Lockdown button/toast after steal, odds chip text scan: PARTIAL
- Lockdown first-appearance toast and label: not run (needs the steal).
- Odds chip HUD (touch-D-hint-collect-odds): readable tier words "Com 55% Unc 25% Rare 12% Epic 6% Leg 1.8% Myth 0.2%" in tier colours, 3 rows of 2, fits. Text scan: not run.
## 4 Collect naming: PASS (visual), Output not fully read
- Hints seen: "Tap Collect to bank your Glow", "Wait a few seconds for 24 more Glow, then tap Collect"; button "Collect / N waiting". No "Glow Jar" visible in any shot. Other hints (jar press-E) not seen.
- Output: server/client console read early in the session showed only the known 3x rbxassetid://203785492 "Asset type does not match requested type"; not re-read at the end.

# Run E (playtest, 801x413 touch, after fix round 3)
2026-12-01, ViewportSize 801x413, TouchEnabled true, fresh mock profile (StudioMemoryProfiles true, player 11086525754, play restarted). passes NOT flipped. Shots: evidence/F24-after-touch-E-<name>.jpg.
Path: free egg hatch -> Collect -> Buy Egg -> tutorial den opened -> walked (character_navigation) to the pad, held Hud.Actions.Steal 2.8 s (mouse tool) -> carry "tutorial" -> walked home; carry completed (granted) before the last waypoint, no teleport.

## 1 First steal ribbon/card: PASS on geometry, screenshot MISSED
- A client Heartbeat logger fired 0.5 s after the "FIRST STEAL!" label became visible and logged geometry and a text scan itself (the ribbon is up only ~3 s and screenshot latency is longer, so no shot of the ribbon exists; touch-E-after-steal-hint.jpg is the frame after it faded, only the follow-up Raid Log hint).
- Ribbon AbsolutePosition 232.3,81.7 Size 336.4x56.8 (x 232-569, y 82-139). Label 249.1,86.2 size 302.8x47.7.
- Card: NOT measured (logger only caught the ribbon chain; the card was not in the log). Card geometry still unverified live.
- Right column: OddsChip 613,96 176x63; BuyEgg 613,163 176x44; Collect 613,211 176x44. Ribbon right edge 569 < 613: clear by 44 px. Left stack: right edge about x 166 (from shot, 1.508 px per unit) < ribbon left 232: clear.
- Text scan at that moment (17 visible labels, TouchGui excluded): 0 bad, 0 TextFits false. Raw TextSize reads 8 on every TextScaled label (engine reports a placeholder), so scaled labels were judged by TextBounds.Y: smallest 16. Odds chip (not scaled) TextSize 14, fits.
- Server: "[TutorialDen] kiddiequake carried the tutorial critter home: granted".

## 2 Lockdown after steal: PASS
- After tapping "Got it" on the Raid Log hint: Lockdown button visible in the right column top (613,96 pre-shift; sits above the Odds chip), label "Lockdown", sub-label "Locks raiders out". First-appearance toast present: purple "Lockdown / Tap it to lock raiders out for a while" (touch-E-lockdown-toast.jpg).
- HUD text scan (same method): all labels TextBounds.Y >= 16 (scaled) and Odds chip TextSize 14, TextFits true for all, none bad. Odds chip: "Com 55% Unc 25% Rare 12% Epic 6% Leg 1.8% Myth 0.2%" in 3 rows of 2, fits.
- Note: Lockdown now pushes into the column top; it does not overlap Odds chip, Buy Egg or Collect in the shot.

## 3 Output
- Server and client: only the known 3x "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type". No other errors from the game. (One "AssistantCommand:5: invalid argument #2 to 'insert'" is from my own probe script, not the game.)
