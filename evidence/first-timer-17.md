# first-timer-17: F19 Report card, phone 801x413 touch (Device Simulator ON), main 1ba1bfc
Setup: StudioMemoryProfiles true, temp ZZ_F19Driver seeded 2 log rows (Incoming @Roblox/id 1, Outgoing builderman/156). No src edits. Screenshots: evidence/first-timer-17-log.jpg, evidence/first-timer-17-card.jpg.

## 1. Raid Log row
Tapped Raid Log (left column). Row 1: "Roblox took ? and 120 Glow", "1h ago . Revenge", buttons Replay / Report / Revenge. Footer line: "Report: tell Roblox about a problem. Replay: watch the raid again."
Confusing: Report is a plain text button between Replay and Revenge, same style as Replay; a child sees three similar buttons and the footer text is small (needed to read it). "took ?" shows a question mark (seed has no critter, likely artifact of my seed). Row 2 is half cut by the list (scrolls; "More" arrow shown) - intended. Report/Replay buttons are small-ish (68x44) but not clipped.
Reads clearly (Report action): yes, mostly, thanks to the footer; "tell Roblox about a problem" is plain.

## 2. Report card
Title "Report", @Roblox, "1h ago". Text: "@Roblox isn't in this server. To report them, find @Roblox in the Roblox app or website, open the menu on their profile and choose Report. If you block them there, you won't be matched with them in raids from your next visit." Small grey line: "Reports go straight to Roblox. This game never sees them." Done (green) and X.
Nothing clipped or overlapping; buttons clear of bottom corners. The Odds side panel is visible dimly behind at right (not blocking).
Confusing for a 9-10 year old: the card does NOT report anything; the player must leave and find the user in the app/website, which is a lot of steps (find, open menu, profile, choose Report). "matched ... in raids from your next visit" and "isn't in this server" are abstract. 4 lines of body text at small size; no word "scared"-type content, nothing frightening. The "game never sees them" line is the faintest text and the only statement that the game doesn't send it; it is low-contrast.
Reads clearly (card): partly. A child understands "go to Roblox to report", not necessarily how.

## 3. Close
Done -> back on the Raid Log with the same row and scroll position at top. As expected. (X not tested this run.)

## 4. Cleanup
Play stopped, ZZ_F19Driver removed, StudioMemoryProfiles cleared, Device Simulator left ON.

## Tooling note
Mouse coordinates did not match screenshot pixels; several taps landed on Replay ("Replay not ready") before I found the offset (screen x = GUI x + ~72 for the buttons here). Not a game defect.
Verdict: Report action reads clearly: yes. Card reads clearly: partly.
