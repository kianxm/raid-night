# fixlist-100-L re-check of handoff 110-ui (rows 39, 49, 54, 60, 61)
Setup: StudioMemoryProfiles true, StudioEvents + StudioEventOpen=haunted_moon_1 (ServerStorage attributes), 801x413. Click offset: sent (x,y) lands at mouse (x-47, y+58); sent (cx+47, cy) with cx,cy = GUI centre.
Output: only the 3 known rbxassetid://203785492 warnings; no errors.

## Row 39 PASS
~11 studs from the stall point, ShopPromptButton billboard (MaxDistance 60) is drawn: gold SHOP button. A real click on it set Menu.Shop.Visible = true. Screenshot: evidence/fixlist-100-L-39.jpg

## Row 49 PASS (weaker proof)
Stood 6 studs from the den critter, critter between me and the stall: NameTag.Enabled=false, SHOP sign clear. The critter was hidden behind the avatar, so the "tag would have been on the sign" case was inferred from Enabled=false, not seen. No before/after control run. Screenshot: evidence/fixlist-100-L-49.jpg

## Row 54 PASS
Menu.Event text read from every label: eventEggNote = "A normal egg with a chance of a special look. Same critters as a normal egg."; no "{" anywhere in the panel; prize note "This critter earns 4K Glow every second. You always get exactly this one."; "Earned today: 0 of 600" present. Screenshot: evidence/fixlist-100-L-54.jpg

## Row 60 PASS
Rebirth card opened from Den > Rebirth (RebirthTestHook seed): Body window 209.7 = canvas 209.7 (no scroll), You keep/You get/Starts over blocks all visible, no Vault/Bag legend, both buttons "Not now" (183x52) and "Rebirth now" (277x52) shown. Screenshot: evidence/fixlist-100-L-60.jpg

## Row 61 PASS
Menu.Event.Close and Hud.OddsPanel.Close are 52x52. A real click at each centre closed its panel (Event Visible false; OddsPanel Visible false). Event panel also now shows a "More" scroll cue under the fold. First click missed by my own offset error (landed 4 px below the X), not an input bug. Screenshots: evidence/fixlist-100-L-61-event.jpg, evidence/fixlist-100-L-61-odds.jpg

## Row 52 NOT RUN (out of budget)
