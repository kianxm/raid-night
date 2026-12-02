# Handoff 72 - world-builder, F18 round 2c (world look)

No scripts edited, not committed. Place saved (cloud version 18). Evidence: `evidence/F18-r2c-spawn.jpg`, `evidence/F18-r2c-den.jpg` (801x413, fresh profile, StudioMemoryProfiles true for the run, now nil). Lights 12 (cap 16, unchanged).
I tried every value below live in Play (fresh profile, one hatch) and the captures show them applied; the code has not been changed, so a real Play still shows the old look until the scripter applies them.

## Cause
Lighting is set in CODE: `src/Server/Services/DenWorldService.luau` `setLighting()` (lines 128-138) overwrites the place values at runtime. Ground and den floor are near-black navy (#0B1026 / 27,31,59), and the ambient is too dim to lift them, so the void reads black.

## For the scripter (DenWorldService.luau)
| what | before | after |
|---|---|---|
| Lighting.Ambient | 45,50,80 | 95,105,155 |
| Lighting.OutdoorAmbient | 80,90,135 | 125,140,195 |
| Lighting.Brightness | 1.5 | 2.5 |
| Lighting.ExposureCompensation | 0 (unset) | 0.3 |
| Lighting.FogColor | 40,44,92 | 60,66,130 |
| Lighting.FogEnd | 650 | 900 |
| Lighting.EnvironmentDiffuseScale | 0.3 | 0.5 |
| ClockTime | 0 | 0 |
| den `Floor` part Color (line ~220 area, NAVY-ish 27,31,59) | 27,31,59 | 54,62,106 |
Keep NAVY/INDIGO/SLATE constants for trims and sign; only the floor and ground need the lift. Pad colour (SLATE lerp) already reads.

## Place properties set and saved
- ServerStorage.WorldKit.ground.Slab Color 11,16,38 -> 50,60,104 (ground).
- Lighting.Atmosphere: Density 0.3 -> 0.25, Haze 0 -> 0.5, Color 110,120,190 (was default grey-blue).
- Lighting.Bloom: Intensity 1 -> 0.5, Size 24 -> 16 (softer neon halos).
- Lighting Ambient/OutdoorAmbient/Brightness/Exposure also set to the table values in the place (the code overrides them until updated).

## The oversized glowing blobs
NOT F18 world kit and not critters (F20). They are the economy props from `IncomeService` (EconomyStation, near line 845 `egg.Material = Neon`):
- `GlowJar` 3x4x3 Neon cyan (the big white glow at the left/bottom of the den view, bloom turns it white),
- `Egg` 2.4x3x2.4 Neon cream/yellow,
- `UpgradePlinth` 4x3x4 purple.
Critters themselves are small (Body 1.8 cube, Glow 0.8 neon, TierLight 0.6/6) and fine. Den lantern PointLight 1.2/24 and street lamp 1.2/30 are fine. Suggest to scripter/ui: make GlowJar about 1.8x2.4x1.8 and Egg 1.6x2x1.6, or SmoothPlastic with a small neon band; the Bloom drop above already shrinks the halo. Not changed (script-owned).

## Notes
- Output: no new errors (the `ContentId rbxassetid://203785492 ... Asset type` warning is pre-existing; the "Character nil" and camera-type messages came from my own probe calls).
- Draw calls and triangles not read (needs Shift+F2).
