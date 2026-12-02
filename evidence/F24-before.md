# F24 BEFORE screenshots (no verdict)
Captured 2026-11-30 on main. Touch = Device Simulator, ViewportSize 801x413, TouchEnabled true. PC = simulator off, 1455x854 viewport (screenshot is 1840x1080), TouchEnabled false.
Method: free-egg Hatch, odds chip, Got it by instance_path mouse taps (pixel taps on menu buttons did not register). Shop, Bag, Den, Settings, Raid log and Raid portal were opened by setting Visible=true on the frame from execute_luau, so their lists may not be populated.
Output: no errors in server or client Output. Only noise: 3x "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type". Mock profile (StudioMemoryProfiles).

| Screen | File | What looks off vs the F24 spec |
|---|---|---|
| Touch HUD at spawn | F24-before-touch-hud.jpg | Glow counter is a big panel top left; 2x3 text-button grid, no icons, "Options" in a core slot; flat pastel fills, dark text, no outline or text stroke; "C 100%" odds chip about 10 px |
| Touch free-egg card | F24-before-touch-freeegg-card.jpg | Same frame as the HUD shot. Navy card with thin yellow border, flat yellow Hatch it! button, dark text, small odds line |
| Touch hatch popup | F24-before-touch-hatch-popup.jpg | Grey circle placeholder instead of a creature or burst; plain sentence, no reward font, no pop; tutorial banner still behind the scrim |
| Touch HUD after hatch | F24-before-touch-hud-after-hatch.jpg | Tutorial banner sits next to the Glow panel; floating critter label is plain text; panel is navy like the world |
| Touch egg/odds panel | F24-before-touch-egg-odds-panel.jpg | Dark navy panel, no violet or ribbon, no red X, list cut off at the bottom; 10 to 12 px captions; Close is a wide flat yellow bar |
| Touch Shop | F24-before-touch-shop.jpg | Rows are empty blank bars with no labels or prices (opened via Visible, so may be unpopulated); no title ribbon, no red X; thin yellow top line |
| Touch Bag | F24-before-touch-bag.jpg | Empty and unlabelled (opened via Visible, may be unpopulated); panel covers half the left button grid; green Close bar |
| Touch Den | F24-before-touch-den.jpg | Panel is same navy as the world; To Bag / To Vault are flat blocks without icons; small hint text; Close bar |
| Touch Settings | F24-before-touch-settings.jpg | Reduced-motion row not visible (cut off or scrolled); sliders flat; Close bar; no red X |
| Touch Raid log | F24-before-touch-raid-log.jpg | Empty (no entries, no empty-state text); only an X and a To my den button; red top line only |
| Touch Raid portal | F24-before-touch-raid-portal.jpg | Empty list, no empty-state text; X is yellow, not red; Refresh button dark flat |
| PC HUD | F24-before-pc-hud.jpg | Free-egg card sits mid screen over the character; Glow panel bottom left with 10 px storage line; hotbar 1-5 at bottom; left strip of flat text buttons; "Odds Common 100%" chip bottom right; hint text 10 px |
| PC Shop | F24-before-pc-shop.jpg | Empty cards with blank buttons, "Loading..." text, Robux/Raid gear headers with nothing under them; no red X |
| PC egg/odds panel | F24-before-pc-egg-panel.jpg | Titled "Night egg"; long thin table, 10 to 12 px text, uneven rows; two stacked yellow bars; no icons |
| PC Settings | F24-before-pc-settings.jpg | Flat grey-lilac Close, flat sliders, no ribbon or red X, large empty space below Reduced motion |

Not captured: Revenge card, Lantern banner, Gear bar and reticle, Raid HUD (timer, carry, gate arrow, result), Onboarding marker, Opt-in card, Breach and Lockdown timers, Toast, Carrying (all need game state or a second player). PC Bag, Den, Raid log, Raid portal not captured (limited to Shop, egg panel, Settings as asked). Shop, Bag, Den, Settings, Raid log and Raid portal were not opened through their real buttons, so contents may differ from a real tap.
Final state: simulator toggled back on (see report), playtest stopped.
