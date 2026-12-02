# Fixlist 100, batch H (playtester)
Studio 3ed7ad57, test place, memory-only profile, viewport 801x413, real clicks. Event opened via ServerStorage StudioEvents=true, StudioEventOpen="haunted_moon_1" (cleared after). 20 shards via EventTestHook "grant".

1. PASS. Event-start toast "Haunted Moon is here! Walk into glowing wisps for Moon Shards" on one toast, two lines, not shrunk or clipped. evidence/fixlist-100-H-1-toast.jpg
2. PASS. Panel how-to "Walk into glowing wisps to get Moon Shards. You keep your shards." fits on one line. evidence/fixlist-100-H-2-panel.jpg
3. PASS (goal case). Pill top "59m 25s left", bottom "Moon Egg: 20/60"; legible; top-left and bottom corners clear. evidence/fixlist-100-H-3-pill-goal.jpg
   Without-goal case (name + time): NOT RUN (a goal was always present; code at EventController.luau:115-119 only read). Pill is hidden while the egg card is open (by design).
4. NOT RUN (needs long onboarding run).

Output: client and server only the three known rbxassetid://203785492 warnings. No errors.
