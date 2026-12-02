# Fix-list rows 36, 37, 38 (batch G), Studio Play, Device Simulator 801x413, memory profiles
Safety: log "[DataService] Studio memory switch (StudioMemoryProfiles) is on: profiles are mock, nothing saves" seen before acting.
Method: ServerStorage.RebirthTestHook:Invoke("seed") (den level 50 + one Legendary critter; returned "seeded: den level 50, canRebirth true"). Real clicks (x+47): Den button, Rebirth button, Rebirth now. (execute_luau require() of DataService gives a separate copy, so the hook is the only way to edit the live profile.)

## Row 36: PASS
Den panel opened by real click. Rebirth button, and under it in gold: "Start your den over with +50% Glow, forever" (readable, clearly bigger than small print, says what restarts). Legend lines below. evidence/fixlist-100-G-36-den-panel-rebirth.jpg

## Row 37: PASS with a nit
Confirm card (real click). Blocks: "You keep: Every critter you own and all your gear"; "You get: Your critters earn x1.5 Glow, forever / +1 Vault slot. Raiders can't take critters in the Vault"; "Starts over: Your Glow goes to 0, collected or not / Den level back to 1, so only 6 spots. Extra critters wait in your Bag". Spots/Vault/Bag are each glossed inline. The legend under it ("Spot: earns Glow, but raiders can take it" ...) shows only the first line; body canvas 252 px vs 210 px window, so the Vault and Bag legend lines are clipped (scrollable, no scroll cue). Buttons "Not now" / "Rebirth now". evidence/fixlist-100-G-37-confirm-card.jpg
Nit: legend clipped at 801x413 (src/Client/Controllers/RebirthController.luau, line 4 block height 58 / body size). Inline glosses make it not blocking.

## Row 38: PASS
Real server rebirth succeeded. Panel closed behind the banner (Den panel not visible, so "Spots x/y" header not covered). Banner: "REBORN!" / "Upgrade your den again! Your critters now earn x1.5 Glow." / "Tap to close". Names "your den" (generic) and what is faster (critters earn x1.5 Glow). HUD shows +570 Glow/s after. evidence/fixlist-100-G-38-success-banner.jpg

## Output
Only the usual 3 rbxassetid://203785492 ContentId warnings from the game. Errors in log are from my own probes (nil profile / DataService not started from a duplicate require, UIGradient.Text), not the game.
Cleanup: Play stopped; no flags set by me; StudioMemoryProfiles untouched.
