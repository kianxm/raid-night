# Fix-list rows 25, 24, 36, 37 (batch F), Studio Play 801x413, memory profiles
Safety: log "[DataService] Studio memory switch (StudioMemoryProfiles) is on: profiles are mock, nothing saves"; StudioMemoryProfiles was already true (attribute read returned nil from Edit execute_luau, but the log line proves it). Fresh profile (glow 0).

## Row 25 (one word, "Grab"): PASS
Fresh profile: free hatch, Collect, Buy Egg, teleported (client) next to the tutorial den pad (-102,-27). Hint reads "Hold Grab to take it!" (Grab highlighted) and the HUD button reads "Grab / Hold to grab", both on screen together: evidence/fixlist-100-F-25-hint-and-button.jpg. Same word. (Source string obSteal earlier read "Hold F to grab it!"; the on-screen touch hint uses "Hold Grab to take it!".)

## Row 24 (den-upgrade refusal stays > 1 s): PASS (real server refusal)
Method: from the Server datamodel I fired Remotes.DenChanged to the player with a copy of the real DenState but glow 9999 (client-side display desync only; server profile stayed at glow 14, nothing saved). HUD showed 9.9K, Shop > Upgrade button showed enabled "Upgrade 500 Glow". Tapped Upgrade (real click on Menu.Shop.Body.Upgrade.Action); server refused with its own reason line.
Timing (client signal log, seconds from arming, tap Activated at 1.93): button went "..." at 1.93; Note changed to "Need 486 more Glow" (the server's reason, server glow 14) at 2.00; button re-enabled at 2.61 (0.6 s delay still there); Note changed back to "6 critter spots" at 6.11. So the refusal line stayed 4.11 s, not wiped at 0.6 s. A second tap reproduced it; screenshot 1.5 s after the tap still shows the line with the button back: evidence/fixlist-100-F-24-refusal-line.jpg. No Busy test needed.

## Row 36 (Den panel Rebirth reason line readable, says what restarts): NOT RUN
Tried: clicking Menu.Strip.DenButton by instance path after closing Shop; the Shop close click and the Den click did not register (Shop stayed Visible=true, Den Visible=false), no screenshot of the Den panel taken. Source only (not a pass): Strings rebirthWhy = "Start your den over with +{pct} Glow, forever".

## Row 37 (confirm card explains Spots / Bag / Vault): NOT RUN
Not reached (needs Den panel open and a rebirth-eligible profile). Source only (not a pass): rebirthReset2 says "only {pads} spots. Extra critters wait in your Bag"; rebirthGain2 says "+1 Vault slot. Raiders can't take critters in the Vault".

## Output
Server/client Output: no errors seen, only the usual 3 rbxassetid://203785492 ContentId warnings (console read early in the run; not re-read at the end).
Note: path-based clicks sometimes did not register on the first try and screenshots can lag one action behind; the Shop button opened only on a later click.
Cleanup: Play stopped; DenChanged fake push was one-off and gone with Play; player attributes UpLog/UpLog2 and _G.UpLog were client-session only (gone with Play). StudioMemoryProfiles untouched.
