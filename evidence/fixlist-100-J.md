# Fixlist 100, batch J (playtester)
Studio 3ed7ad57, test place 140078354239554, viewport ~801x413. ServerStorage attributes StudioEvents=true, StudioEventOpen="haunted_moon_1" set in Edit, cleared after (both nil now).
WARNING: I did NOT set ServerStorage StudioMemoryProfiles=true. Output showed "[DataService] loaded 11086525754 (schema 1, glow 963009)" and "[ProfileStore]: ... data will be saved". So the run used the studio user's real profile in the TEST place (not a live game), and I granted +100 Moon Shards to it via EventTestHook (shards 43 -> 143). The grant may have been saved. Owner should know; I could not undo it.

## Row 54: FAIL (3 of 4 parts pass; "bonus look" still in the Moon Egg card)
- Toast: "+100 Moon Shards" appeared at the bottom of the screen while the Event panel was open. It does NOT cover the panel title "Haunted Moon" (it overlaps the panel's bottom edge/More button). PASS. evidence/fixlist-100-J-1-toast-panel.jpg
- Label: "Earned today: 100 of 600" shown under "Moon Shards". PASS. (same screenshot)
- Mew card: button reads "You got it!" (grey), not "Sold out". The Mew was already owned (state bought=1 before I did anything), I did not buy it. PASS. evidence/fixlist-100-J-3-mew-card.jpg
- Wording: no visible "tier" (header reads "How rare the critter is"; "Chance of a special look"). BUT the Moon Egg card still says "A normal egg with a bonus look. Same critters as a normal egg." (Strings.luau:444 eventEggNote). FAIL. evidence/fixlist-100-J-2-egg-card.jpg
- Also: dev-facing "Secret critter" text is fine; Strings.luau:447 eventPrizeNote still has {tier} placeholder but renders as "Secret".

## Row 55: PASS
- Pill visible on HUD (59m 47s left / Moon Egg: ready!). evidence/fixlist-100-J-4-pill-visible.jpg
- Opened Egg odds panel via Hud.Actions.OddsChip: EventPill.Visible = false, panel shows, pill not drawn over it. evidence/fixlist-100-J-5-odds-pill-hidden.jpg
- Toggled the chip again: panel closed, EventPill.Visible = true again.
- Second menu: the Event panel (Menu.Event, opened by tapping the pill) also had EventPill.Visible = false, and screenshot 1 shows no pill. Menu.Strip.ShopButton clicks did not register, so the Shop menu was NOT run.
- Limitation: close X buttons (Menu.Event.Close, Hud.OddsPanel.Close) did not respond to path or coordinate clicks; I restarted Play to recover. Not judged a game bug, possibly the simulator input.

## Output
Client/server: only 3x "ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type" (known). No errors, no script warnings.
Abuse testing of remotes was out of scope for this batch.
