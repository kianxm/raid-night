# Handoff 70 - scripter, F18 fix round 2 (server side)

## What changed
- `src/Server/Services/DenWorldService.luau`: `ShopPrompt` is now parented to an `Attachment` (`ShopPromptPoint`) on the `ShopStall` part, at local (0, 0, -(stallDepth/2 + 1.5)), i.e. the counter front on the street/den side, chest height (stall centre is 3 studs up). Name, ActionText "Shop", `RequiresLineOfSight = false` kept.
- `src/Client/Controllers/ShopController.luau` `wireStallPrompt` (minimal): if the prompt's parent is an Attachment, use that Attachment's parent as the stall. `watchStallBadge` needed no change (it searches parts).
- No Types/Net/Config change, so no contracts.md change.

## Prompt result
Studio check: the prompt is Enabled, its billboard Adornee is `ShopStall.ShopPromptPoint` (world -115, 3.9, -31.5), 6.5 studs from the player, and the default `PlayerGui.ProximityPrompts.Prompt` exists. But the Studio screen capture did NOT draw it (`evidence/F18-r2-prompt.jpg`). Control test: a plain BillboardGui with `AlwaysOnTop = false` at the same spot IS captured; one with `AlwaysOnTop = true` is not, and the default prompt UI is `AlwaysOnTop = true`. So the capture path (and maybe first-timer 15's device view) does not render AlwaysOnTop billboards, which is not fixed by moving the attachment. I could not prove on-screen visibility. Suggested next step (client, not done): a Custom-style prompt (`Style = Custom`, draw our own non-AlwaysOnTop BillboardGui with a "Shop" button on `PromptShown`), or confirm on a real device/emulator. Prompt trigger itself is unaffected.

## Spawn view
Fresh player spawns at den-local (0, -18) facing the street; default camera looks along the facing, pitched about -15 degrees. For den 1 the stall is at world (-115, -28), spawn (-102, -82): it IS in the 801x413 frame at about x 464, y 146 (projected, on-screen true), 54 studs away, near the horizon. In the screenshot (`evidence/F18-r2-spawn.jpg`) it is a tiny dim speck at the horizon and the centred "Hatch your free egg" card (x 245-555, y 140-310 at 801 px) covers it; the HUD stacks (left under x 170, right over x 590) leave only a very narrow free band. The gold SHOP pill is not drawn during the free-egg card state. I did not move the stall: the only slots clear of both the card and the HUD are about 28-34 studs off axis, outside the den frontage and fighting the clearance specs and the onboarding marker for no real gain. Leaving it. The better lever is client side: show the pill (or hold the card) so the stall is not covered at spawn.

## Verify
- `lune run tests/run.luau` 764 passed, 0 failed; `stylua src tests tools` clean; `selene src` 0 warnings; `luau-analyze src/Shared/*.luau src/Shared/Data/*.luau` clean. `mapCost` untouched (Attachment is not counted in specs; budget numbers unchanged).
- Studio mirror: DenWorldService 22985 bytes (file 22985), ShopController 22111 (file 22111); `ShopPromptPoint` present at runtime.
- Play at 801x413, fresh profile (`StudioMemoryProfiles` true for the run, reset to nil after). Output: only the existing "ContentId rbxassetid://203785492" lines; no new errors. (The two camera-type lines are from my own test camera.)
- Evidence: `evidence/F18-r2-spawn.jpg` (spawn view), `evidence/F18-r2-prompt.jpg` (6.5 studs from the stall, hatch card hidden for the shot, prompt not captured, see above).

## Open questions
- Does the prompt show on a real device? If not, a Custom prompt is needed (ui-builder).
- Not committed.
