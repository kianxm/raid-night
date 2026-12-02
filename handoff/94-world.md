# 94 World: F23 wisp templates

Built in Studio (non-script): `ServerStorage.EventAssets.Wisp_Faint / Wisp_Bright / Wisp_Haunted`. Each is a Model
(PrimaryPart `Core`) of two anchored Neon ball Parts (Core + translucent Halo), one PointLight (shadows off) and
one ParticleEmitter (default sparkles texture). No scripts, meshes or images.

| Kind | Core | Halo | Size | Light (range/brightness) | Particles/s |
|---|---|---|---|---|---|
| Faint | lilac 175,150,255 | violet, 0.75 transp | 1.8 | 12 / 0.5 | 2 |
| Bright | gold 255,215,90 | orange, 0.65 | 3.0 | 16 / 1.0 | 4 |
| Haunted | green 60,255,130 | violet 150,70,255, 0.5 | 4.0 | 20 / 1.6 | 6 |

Budget: 1 light per wisp, max 6 alive = 6 lights added (F18's 16 lights in view -> 22 worst case, only if all 6 are in view;
shadows off). Max 6 emitters, under 36 particles/s.

Forced-event Play (StudioEvents/StudioEventOpen/StudioMemoryProfiles): "haunted_moon_1 started", wisps spawned as Models
(kind Faint) from the templates, no errors. The `ContentId rbxassetid://203785492 ... Asset type does not match` warnings
are not from these templates (my emitters use rbxasset sparkles_main.dds); likely an older kit piece, for the scripter to check.
Overrides cleared, Play stopped, place saved.

Evidence: evidence/F23-wisps.jpg (801x413, edit-mode copies under event Lighting; copies and lighting restored).

Lighting: playable on the grey floor, wisps and ground read fine. Note WispSpawn tags are applied at runtime (0 in edit mode).
No change proposed to Config.Events lighting. If real dens look too dark on a phone, first raise Brightness 1.2 -> 1.6.
Ids needed: none.

Caveat: while shooting I overwrote edit-mode Lighting Ambient/OutdoorAmbient/ColorShift_Top/FogColor without recording the originals (Brightness 2.5, Fog 0/100000, ClockTime 0 were restored). I reset the four colours to Roblox defaults (70,70,70 / black / 192 grey); check them if the place had custom values.
