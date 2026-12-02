# F06 single-client stand-in checks (2026-12-01)
Single-client Play, StudioMemoryProfiles true, stand-in den 2 (owner -1000001), raider = the one client (kiddiequake). Driven through ServerStorage.RaidTestHook plus server-side teleports and Humanoid:MoveTo. Not done: any two-client check (tag mid-carry by a real owner, live revenge, den ownership across players). `passes` untouched.

## 1. Out-of-range and teleport
- Grab from own den (client ~75 studs away): `false OutOfRange`. Log: `grab refused for kiddiequake (den 2 pad 1): OutOfRange`.
- Distance 14.0 and 11.3 studs from the pad (grabRange 10): `false OutOfRange`. 6 studs: allowed.
- Bad args: pad 9 and pad -1 `NothingOnPad`; plot "x" `BadRequest`. Rapid repeat calls: `RateLimited`.
- Teleport next to the pad (skipping any path) then grab: allowed (`true`). The code only checks range, so entering without a path is not itself refused.
- Teleport while carrying (client sent into own den): log `kiddiequake dropped dusk_mouse (TooFast); back on den 2 pad 1`. Stand-in pad list unchanged afterward (dusk_mouse:Pad1 back, 1 lock cleared, 0 locks).
- Stand-in critters before and after: dusk_mouse x3 slots (Pad1, Inventory, Vault), nebula_owl Pad4, noodle_weasel Pad2, storm_hare Pad3; identical.

## 2. Lockdown (Config lockdownSeconds 45)
- Started via hook: `true nil`; log `[Lockdown] den 2 locked until ...968.97, ready again at ...1088.97`. LockdownUntil - start = 45.0 s; cooldown to ReadyAt 165 s after start (45 + 120).
- Raider already inside when it started: not moved (position unchanged), could leave (teleported out, stayed out, not pushed).
- Raider inside at start could still begin a grab (`true`; it was cancelled when I moved away: `grab hold cancelled ... OutOfRange`). Matches design ("raiders already inside may stay").
- Re-entry by teleport during lockdown: pushed out to 15.2 studs from the pad; grab `false LockdownActive` (also at T-2 s remaining: still pushed out, 15.2 studs).
- After expiry (T+1 s): entry kept (5.8 studs from pad), grab `true`. Note the den attribute LockdownUntil stays at the old value after expiry (display only).

## 3. Loss limits (real steals, escape committed with `transferLive Committed`)
- Steal 1 (dusk_mouse, pad 1) escaped. Immediate grab of pad 2: `false PostLossSafety`; also at T-1 s before the window ended (60 s). After the window: allowed.
- Steal 2 (noodle_weasel, pad 2) escaped. Grab of pad 3 after the window: `false PairLimit` (maxStealsPerPairPerDay 2).
- Daily protection: cleared and reseeded the stand-in (resets its counters), stole nebula_owl (pad 4, the top-rate pad): den attribute `LiveProtected` true; grab of pad 3 after the safety window: `false LiveProtected` (protectionLossShare 0.5).
- Marker: Client text comes from src/Client/Hud/DenStatusMath.luau ("Protected", else "Safe for m:ss"). I did not capture a screenshot of the marker, so the on-screen text is not seen by me. Den attribute LiveProtected was seen true.
- Not tested: a protected den's "Safe for" countdown text.

## 4. Output
- Server and client Output otherwise clean except:
  - `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (x3, at startup, pre-existing; likely a bad asset id used in the world build, not a raid error).
  - One error caused by my own harness, not the game: `ServerScriptService.Server.Services.DenWorldService:578: attempt to index nil with 'spawn'` (my execute_luau required a second copy of the module). Ignore.
- No other errors or warns.
