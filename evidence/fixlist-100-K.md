# fixlist-100-K (rows 39, 40, 41, 42, 52) - tester, memory profile (StudioMemoryProfiles attr = true), 801x413
Output: only the 3 known rbxassetid://203785492 warnings; no errors. (DataService loaded a real userId key 11086525754 but as a mock profile; nothing saved.)

## Row 42 ground, normal night: PASS-ish (not ticked: one oddity)
Screenshots: fixlist-100-K-2-ground-normal-pad.jpg, -1-ground-normal.jpg. Ground reads mid indigo-blue with lit lane edges, not near-black.
Oddity: in both shots the lower ~third of the frame is a flat near-black band (below the den pad edge) while the camera was Scriptable and HUD hidden;
not seen in the normal camera shots (-0-spawn.jpg, -4-pill-hint.jpg). Probably the den slab edge / void under the camera, not confirmed.
## Row 52 wisps (event on): spacing/count PASS, toast NOT RUN
Server log over 130 s: spawns at +8,+20,+32,+44,+57,+69,+81,+93,+105,+117,+129 s (12 s spacing); untouched life 60 s; max alive 5, never 6.
Wisps with pillars visible from the spawn/den area in -3-wisps-distance.jpg (about 40+ studs). I did not walk through a wisp, so the "+N Moon Shards" toast was NOT SEEN by me.
Event pill "1h 59m left / Moon Egg: 0/60" shows (-4-pill-hint.jpg).
## Row 40 den marker beside SHOP pill: NOT RUN
The marker (Onboarding.Marker) only shows for onboarding targets (tutorial den / jar / own den during the carry). In this run onboarding was at "Tap Collect" (touch), marker Visible=false. Reaching the carry step was out of budget.
## Row 41 hint back to Collect: NOT RUN
Glow 0 (no Collect done), stored "waiting" climbed 0 -> 255 over ~4 min but the next goal is Buy Egg 400; did not reach 400 or finish onboarding in budget.
## Row 39 ShopPromptButton: FAIL, cause found (partial) - not ticked
Stall prompt Den1.ShopStall.ShopPromptPoint.ShopPrompt: Enabled true, Style Custom, MaxActivationDistance 14, RequiresLineOfSight false. PromptShown and PromptHidden do fire (probe counted 1/1; the billboard exists in PlayerGui).
Billboard PlayerGui.ShopPromptButton: Enabled true, Adornee = ShopPromptPoint attachment, Size 150x56 px, AlwaysOnTop false, MaxDistance 22 (= MaxActivationDistance + 8).
AbsolutePosition of Button is 0,0 for ANY world billboard, so it is not a valid "drawn" test.
Finding A (the round-3 symptom): BillboardGui.MaxDistance is measured from the CAMERA, not the character. At 10.7 studs from the stall the default third-person camera was 22.52 studs from the attachment (>22), so the button was culled: -5-stall-10studs-no-button.jpg (no gold button). At 6.7 studs (camera 18.9) the gold SHOP button is drawn (-6-stall-7studs-tap.jpg). Fix idea: MaxDistance = MaxActivationDistance + ~25 (or 60).
Finding B (open): a tap at the drawn button (GUI approx 408,141, request x +47 = 455,141) did NOT open Shop (Menu.Shop.Visible false, no panel in the screenshot). One tap at 453,160 (projected centre) also did nothing. Possible: the draw offset (projection of the attachment said y=160 but the pill drawn at y~141), onboarding "Tap Collect" gating of menus, or the billboard Button.Activated not receiving mouse. Not isolated. Row 39 still FAIL / needs a builder.
Side observation: when I set AlwaysOnTop = true the gold pill disappeared (client-only diagnostic, restored). Unexplained.
