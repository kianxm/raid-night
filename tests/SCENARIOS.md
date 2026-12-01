# Scenarios

Each scenario: steps, and what must be true at the end. Testers save evidence in
`evidence/<feature>-<scenario>.md` with the Output quoted exactly and one screenshot path.
Run `lune run tests/run.luau` first; a red run is a fail. Use test profile ids (at or below
-1,000,000) and `ServerStorage.StudioMemoryProfiles = true` unless the scenario says "real save".
Only the designer and the owner change this file.

| # | Scenario | Feature | Must be true |
|---|---|---|---|
| 1 | **Join as a new player.** Empty data, small phone screen | F02 | The free egg hatches within 10 seconds of spawning. No errors in client or server Output |
| 2 | **First five minutes.** Follow only what the screen says | F02 | Place, collect, second egg, guided tutorial steal, critter home. Record seconds to each step and every moment the next step wasn't obvious |
| 3 | **Core loop once.** Hatch, place, wait, collect, upgrade the den | F03, F04, F05 | Glow rises at the shown rate, collect banks it once, the upgrade costs the server's price |
| 4 | **Can't afford.** Try an egg, a den upgrade and gear with too little Glow | F04, F05, F11 | Refused on the server; the UI says why; Glow unchanged |
| 5 | **Leave and rejoin (real save).** | F01 | Glow, critters, den, settings, onboarding step and gear all restored |
| 6 | **Offline income.** Leave for a few minutes, rejoin | F03 | Stored Glow grew by rate × time, capped at storage |
| 7 | **Server shutdown.** Stop the server with a player in it | F01 | The save is written; rejoin restores it |
| 8 | **Live steal, two clients.** B grabs A's critter and carries it home | F06 | The critter leaves A and arrives at B exactly once. A's raid toast and B's outcome card show |
| 9 | **Tag and lockdown, two clients.** A tags B mid-carry; A locks down | F06 | B drops the critter and it returns; lockdown refuses entry for 45 seconds; raiders inside can leave |
| 10 | **Live loss limits.** Steal from the same den again at once, a third time that day, and past the daily protection | F06 | Each is refused with the right reason; the den marker shows "Safe" or "Protected" |
| 11 | **Leave mid-carry.** The raider leaves while carrying; then the owner leaves mid-carry | F06, F07 | No critter is lost or duplicated |
| 12 | **Forced stop mid-transfer.** Stop the server between debit and credit, five times | F07 | After recovery: zero duplicates, zero losses, each transfer committed once |
| 13 | **Async raid.** `asyncRaids` on. Open the portal, raid an offline test den, escape | F08 | One critter and 25% of stored Glow move through escrow; the defender is shielded for 4 hours; vault critters untouched |
| 14 | **Async refusals.** Target a shielded den, a new player, a blocked player, the same player a third time | F08 | Never offered or refused with the right reason |
| 15 | **Raid log and revenge.** Log in as the raided player | F09 | The log names the raider and the critter; revenge ignores the shield once and pays +10%; a second revenge on the same token is refused |
| 16 | **Block list cannot cancel revenge.** The raider reports the victim as blocked, then the victim takes revenge | F16 | The revenge raid still starts |
| 17 | **Gear.** Use each of the five gear items in a live raid | F10 | Each works, respects its cooldown and its switch; unowned gear is refused |
| 18 | **Robux product, Studio test purchase.** `purchases` on. Buy a shield; deliver the receipt twice | F12 | Granted once in ProcessReceipt; the second delivery grants nothing |
| 19 | **Receipt before the profile loads.** | F12 | NotProcessedYet, then granted once after load |
| 20 | **Restricted player.** PolicyService says paid random items are restricted | F12 | Glow-raising products are not offered and never apply |
| 21 | **Notification opt-in.** Complete the first real raid | F13 | The opt-in card appears once, only then; "Not now" records no prompt |
| 22 | **Analytics.** Play scenarios 1 to 3 and 13 with the analytics log open | F14 | Every event in `design/ANALYTICS.md` for those actions fires once, in funnel order, with no names or typed text |
| 23 | **Bad remote arguments.** For every request in `Net.Requests`: wrong type, negative, huge, NaN, another player's id | all | All refused; Glow and critters unchanged; no server error |
| 24 | **Remote spam.** 100 calls in a loop on each request | all | Rate-limited per `Net.Limits` |
| 25 | **Phone screen.** Every screen in `design/GDD.md` at 667×375 and 844×390 | F15 | Every button reachable; nothing under the thumbstick, jump button or top bar; bottom corners and top left clear |
| 26 | **PC and gamepad.** Hotbar keys 1–5 and Q; play the loop on a gamepad | F15 | Keys open the right screens; the loop is playable on a gamepad |
| 27 | **Reduce Motion and sound sliders.** | F15, F21 | Motion effects stop; music and SFX follow their sliders |
| 28 | **Slow network.** Add latency in Studio's network settings | all | The UI never hangs waiting for the server |
| 29 | **Two servers.** Join the same account from a second server | F01 | The older session is kicked; the save is not corrupted |
| 30 | **Four clients, ten minutes.** Free play | all | No errors in any Output; nothing leaks between players |

Scenarios 8 to 11, 17, 29 and 30 need more than one client. If Studio's multi-client test
can't be driven, write "not run" in the evidence file and leave the feature failing.
