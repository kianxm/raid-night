# fixlist-100-M row 52 (Haunted Moon wisps)
Setup: StudioMemoryProfiles true, StudioEvents true, StudioEventOpen=haunted_moon_1; 801x413; seed hook used (den level 50). Output: only the 3 known rbxassetid://203785492 warnings and the Assistant camera-type note; no errors.

## (a) "+N Moon Shards" toast: PASS
Walked into a Faint wisp: toast "+1 Moon Shards" (PlayerGui.RaidToast.Toast.TextLabel), pill Moon Egg 0/60 -> 1/60. Second pickup: toast again "+1 Moon Shards", pill 2/60. Shard count read from the pill (client label of the server push), not from the profile directly. Screenshots: evidence/fixlist-100-M-52-toast1.jpg, evidence/fixlist-100-M-52-toast2.jpg

## (b) Wisp visible from distance: PASS
~40 studs away, wisps (Faint, 4 to 5 alive) show a bright violet orb with a glow halo and a vertical light beam against the dark plaza; visible at phone size. Screenshot: evidence/fixlist-100-M-52-far.jpg (camera was not exactly 40 studs from the nearest wisp; avatar is in the foreground, beams visible behind it).

## (c) A wisp near the player's spawn in the first minute: FAIL
Wisp spawn parts (Workspace.World.WispSpawns, 6 parts) sit on a ring of radius 15 around the origin. On join the character stood at (-102, 4, -82); wisps were 116 to 145 studs away. No wisp existed at ~15 s after start; 5 existed at ~35 s. None spawns within reach (pickupRange) of that start position. Caveat: this was the spawn position of the first load before the seed hook; I did not check whether the real first-time spawn is elsewhere.

## Not checked
maxAlive/spawn interval (Config now spawnEverySeconds = 12, maxAlive 6; not measured). No fast-loop/abuse test (no wisp remote: pickup is server-side only).
Cleanup: event attributes cleared, StudioMemoryProfiles left on, Play stopped.

## Batch M2
Setup: fresh in-memory profile (StudioMemoryProfiles true, no seed hook, no event attributes), 801x413. Clicks done with user_mouse_input instance_path (raw x/y clicks did not register at all this run).
Fresh spawn (row 52c): HumanoidRootPart at (-101.9996, 3.996, -81.9993) with glow 0 (fresh profile). Tutorial den opens at (-102, 0.7, -22). Wisp ring is radius 15 about the origin, so first spawn is ~130 studs from the nearest wisp spawn: 52(c) stays FAIL.

## Row 41 (stale Collect hint): PASS
Flow: Hatch -> Nice (Collect 40 waiting, hint "Tap Collect to add your Glow to your total") -> Collect (Glow 75) -> Buy Egg deal 10 Glow (Drama Possum, Glow 65, +9/s) -> carry step -> first steal -> "Got it". Next egg then read "Need 335 Glow" (Glow 65), jar kept building without a Collect: 46, 92, 221, 386, 454, 519, 567, 680 waiting (past 335 and past 400).
After "Got it" the hint read "Your Glow is ready. Tap Collect again!" with Collect "680 waiting". Pointed back to Collect, not stale. Screenshot: evidence/fixlist-100-M-41-hint.jpg
Note: the Lockdown tip card was also on screen at the same moment (separate card, not the hint).

## Row 40 (den marker vs head): NOT RUN (inconclusive)
Carry step seen only with the player facing away from the home den: marker "Your den / Turn around" sits at the bottom of the screen, well below the head, not covering it. Screenshot: evidence/fixlist-100-M-40-carry-away.jpg
The case in the row (marker sliding below the SHOP pill while walking toward the den) was missed: character_navigation ignores speed_multiplier and walked the whole way home and delivered in one call. Needs a retry with manual walking (keyboard input) on a new fresh profile.

Output (client+server, whole run): only the 3 known rbxassetid://203785492 warnings, plus normal [TutorialDen]/[DataService] info lines. No errors. Play stopped, StudioMemoryProfiles left on.
