# Handoff 100: world-builder, fixlist items 42 and 52

Studio `3ed7ad57-...`, test place 140078354239554, saved (version 27). Nothing published. Viewport 801x413.
Test switches used (ServerStorage attributes): StudioEvents, StudioEventOpen = haunted_moon_1, StudioEventSeconds = 7200,
StudioMemoryProfiles. All cleared afterwards (attributes now empty). Fixlist rows not ticked, no commit.

## Item 42: ground (partly done; the rest is a Config/script value)
- The ground is built by code, but its look comes from the kit template. `DenWorldService.luau` line 414-419 makes
  `Ground` with `Color = NAVY` (#0B1026), then `Kit.dress(ground, "ground")` clones `ServerStorage.WorldKit.ground`
  and makes the code part transparent. So the template colours are what players see.
- Changed (non-script, `ServerStorage.WorldKit.ground`):
  - `Slab` 323c68 -> 4d5a96 (slate #2E3552 tinted toward the fog blue-violet; same hue family).
  - `Street` 2e3552 (slate) -> 414b78. `Lane` left at 465073.
- Fallback colour if the kit is ever missing: line 418 `NAVY` -> `INDIGO` (#1B1F3B), already defined at line 63. Not edited.
- Finding for the scripter: during Haunted Moon the ground still reads dark because event lighting is very dim
  (Brightness 1.2, Ambient 42,10,61, OutdoorAmbient 59,18,80, set by `EventService`; the Haunted Moon row in
  `src/Shared/Config.luau`/`Events`). Normal night is Brightness 2.5, Ambient 95,105,155, which lights the new
  slab colour much better. Suggest raising event Ambient to about (70,60,120) and OutdoorAmbient to about (90,80,150).
  The new slab colour is only visible at full strength in normal night; I did not take a normal-night screenshot.
- Not tested: dim brown critters against the ground (item 50).

## Item 52: Faint wisp (done) and the toast
`ServerStorage.EventAssets.Wisp_Faint` (Bright and Haunted untouched):
- `Core` size 1.8 -> 2.6 (Neon, af96ff); `Halo` 3.06 -> 5, transparency 0.75 -> 0.7.
- `Core.PointLight` Brightness 0.5 -> 0.8 (same single light, none added).
- `Core.ParticleEmitter` Rate 2 -> 8, size 0 / 1.2 / 0, LightEmission 1 (built-in sparkles texture).
- New `Beacon` part: Neon b49cff, 0.3 x 10 x 0.3, transparency 0.6, no collide/touch/query, no shadow, 3.5 studs above Core.
  A thin pillar readable above the fog line. No light, so the F18 budget is unchanged (16 lights in the workspace, 12 in dens, 1 per wisp as before).
  `EventService.locked()` anchors and makes it non-touchable, and the pivot is still `Core`.
- Seen in Play at about 40 studs and 45 studs: both the glow and the pillar are readable (`world100-after.jpg`).
- Toast: `EventController.luau` `apply()` (line ~630) shows `Strings.eventGained` ("+{n} Moon Shards") whenever the pushed
  state has `gained > 0`; `EventService` `pushTo` sends `gained` after each pickup (and after a grant). Seen in Play on a
  wisp pickup ("+1 Moon Shards" at the bottom). So a toast fires on each pickup. Caveats: the cap case shows
  `eventCappedWith` once a day, and later capped pickups show nothing. In first-timer-22 the toast was missed because the shot was 2 s late.
- Left for scripter: none required. Optional: consider whether the toast should be larger/longer; first-timer-22 also noted it draws over the open panel title.
- Spawn near the player's start in the first minute is a spawn-pattern question (wisps spawn on a ring of radius 15 at the plaza centre; the player spawns in a den at about (-102, -82)), not changed.

## Output
No errors from my changes. Pre-existing warning x3: `ContentId rbxassetid://203785492 failed: Asset type does not match requested type` (not investigated; likely a kit/sound id).

## Screenshots (`evidence/`)
- `world100-before.jpg`: old wisps (small purple dot far right, bright pair) and old dark ground, Lantern Night on. Camera pose differs from the after shot (taken via the character camera).
- `world100-after.jpg`: new Faint wisps with pillars at about 40 studs, new ground. Free-egg card, onboarding and hatch popups were hidden locally for the shots.
