# Handoff 73 - scripter, F18 round 2d (lighting values + economy props)

Not committed.

## Changed
- `src/Server/Services/DenWorldService.luau`: `setLighting()` now Ambient 95,105,155; OutdoorAmbient 125,140,195; Brightness 2.5; ExposureCompensation 0.3 (new line); FogColor 60,66,130; FogEnd 900; EnvironmentDiffuseScale 0.5. Den `Floor` Color 54,62,106 (was INDIGO; INDIGO constant kept for trims). The code does not touch Atmosphere or Bloom, so the place values (Density 0.25, Haze 0.5, Bloom 0.5/16) stand.
- `src/Server/Services/IncomeService.luau` (EconomyStation): Egg 2.4x3x2.4 -> 1.7x2.1x1.7, Neon -> SmoothPlastic; GlowJar 3x4x3 -> 2.1x2.8x2.1, Neon -> Glass (Transparency 0.3, colour kept). No lights added (12, cap 16). Names, prompts, positions (floor-seated by size) unchanged; UpgradePlinth untouched.

## Verify
- Four commands clean (764 tests pass, stylua, selene 0 warnings, luau-analyze clean).
- Studio mirrored: DenWorldService 23048 bytes and IncomeService 41260 bytes match the files; markers found.
- Play 801x413, fresh profile (StudioMemoryProfiles set, cleared after): `evidence/F18-r2d-spawn.jpg`, `evidence/F18-r2d-den.jpg` (den view; Egg and jar are now small, no white blobs). Lights 12. Output: only the known ContentId lines.

## Open
- The captures are the Studio capture size, not exactly 801 px wide. The den close-up uses capture camera params (own camera script was reset).
