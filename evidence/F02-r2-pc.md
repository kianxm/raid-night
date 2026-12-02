# F02 round 2, PC (Device Simulator OFF)
Client: ViewportSize 1455x854, TouchEnabled false. Empty data: `[DataService] loaded 11086525754 (schema 1, glow 0)`, StudioMemoryProfiles true. Lune 669/0.
Timing from the server probe (spawn = CharacterAdded 3647.29):
- free egg hatched (critters 1, step 2 auto-placed): +3.71 s (one mouse tap on "Hatch it!", first tool call after start)
- collect by E at the Glow Jar (step 3, glow 14): +17.3 s
- Buy 50 Glow in Eggs panel (critters 2, step 4, glow 10): +75.4 s (I had to wait about 40 s for Glow: collecting early banked only 14, price 50, income +1/s)
- carried home (critters 3, step 5): +93.5 s
Tool latency dominates all but the hatch gap; the 40 s Glow wait is real game time (a slow-start for a player who collects at once).

## Specific checks
- Collect hint on PC reads "Press E at the Glow Jar to bank your Glow" (pc-1, pc-2): names the jar and E. PASS.
- Jar marker shows: pill "Glow Jar / 30 studs" with tail, over the jar (pc-2). PASS. E press banked Glow (0 to 14) and the hint moved on (pc-3).
- Left stack: Shop, Bag, Den, Options, one column, 84x48, no overlap with chat area, Glow panel (bottom left) or hotbar (pc-2). PASS. The "Your den" off-screen marker pins right beside the stack without covering it (pc-7).
- Raid log on PC: there is no Raid log button in the left stack (Menu.Strip has only Shop, Bag, Den, Settings) and no feed box was visible at the top right at any point (no raids happened). So the top-right feed could not collide with anything, but it was not seen at all. The raid-log tip (pc-9) says "Raids on your den show up in the Raid Log" while no visible control opens it. Not verified where a PC player opens the log (maybe the Den menu); the Raid hotbar slot is highlighted from the start.
- Odds panel via Eggs slot (pc-4): the hint banner is hidden while it is open (no clipped title). The panel bottom (Close button) overlaps the hotbar top edge, covering the Eggs/Raid/Shop labels row: layout nit.
- Eggs slot is a no-op while Glow is under the price (clicked at 14 Glow, nothing opened). The hint "Tap Eggs, then Buy" gives no reason; the player must wait for Glow. Unclear moment.
- Steal hint "Walk to the glowing den and hold F to grab" with pill "Glowing den 45 studs" (pc-6). Grab by F hold worked. Then "Carry it home to your den!" with the carried pill and marker "< Your den 40 studs" (pc-7). Carried pill and the world nameplate "Dusk Mouse Common" are stacked and touch (pc-7): minor.
- Nameplates of three critters on the den overlap when viewed from behind (pc-8, pc-9).
- Steal prompt on PC: the ProximityPrompt billboard (E, F key) is never drawn in captures here, including the Glow Jar's. So absence of a prompt in screenshots is a capture/harness limit, not necessarily a game bug; it could not be judged visually on touch either.

## Errors
Only the known 3x `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`. No server errors; TutorialDen lines normal: `[TutorialDen] kiddiequake carried the tutorial critter home: granted`.

## Blocked? Nothing blocked on PC.
Screenshots: evidence/F02-r2-pc-1..9 (jpg).
