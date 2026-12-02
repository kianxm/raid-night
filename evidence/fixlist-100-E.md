# Fix-list rows 25, 24, 59, 57, 58 (batch E), Studio Play 801x413, memory profiles
Safety: ServerStorage StudioMemoryProfiles true; Output showed "[DataService] Studio memory switch (StudioMemoryProfiles) is on: profiles are mock, nothing saves" before any action. Test dens -1000101/-1000102/-1000001 "memory only, never saved". Studio player's own profile loaded from the mock store.

## Row 59 (onboarding banner hides during a portal raid): PASS
Steps: fresh profile, free hatch, Collect, Buy Egg -> onboarding reached "Walk to the glowing den" (banner "Leave your den to steal a critter" + marker "Glowing den 60 m", evidence/fixlist-100-E-59-baseline-banner.jpg). Set StudioAsyncRaids (play only), seeded MatchmakingTestHook, opened Raid portal, tapped Raid on -1000101 ("[AsyncRaid] kiddiequake started raid ... on -1000101").
Saw: RaidHudActive=true; every Onboarding TextLabel (banner, Got it, marker) had an invisible ancestor (hidden); raid HUD clean (evidence/fixlist-100-E-59-during-raid.jpg). Raid ended by Timeout ("ended: Timeout"), RaidHudActive nil, banner + marker back (evidence/fixlist-100-E-59-after-raid-banner.jpg).
Note: the Den menu button does not end a raid; only the 3 min timeout did.

## Row 58 (card hides when a raid starts while showing): PASS (flag set client-side, not a real raid)
Steps: server fired PromptNotificationOptIn; raid result cleared; card showed (evidence/fixlist-100-E-58-card-showing.jpg). Real raid start was not clickable under the card, so from the client I set LocalPlayer attribute RaidHudActive=true (what a raid start does). Saw before=true, 0.5 s after flag=false (hidden), still false after clearing flag. Server report received {shown=false, accepted=false} (decline path).

## Row 57 (wait capped if RaidHudActive sticks): PASS
Steps: connected a server listener on ReportOptInResult, set RaidHudActive=true on the client, fired the push. Card stayed hidden for 100 s of polling; server logged report 90.06 s after the push: {shown=false, accepted=false}. Matches MAX_WAIT_SECONDS=90. Cleared the flag; card did not appear after.

## Row 25 (Hold/Grab wording): NOT RUN in Play (code reading only, not a pass)
Source: Strings.luau obSteal = "Hold F to grab it!", steal = "Grab", stealHold = "Hold to grab"; the old "Hold Steal" text is gone. I did not reach the tutorial steal step on screen, so the hint and button were not seen.

## Row 24 (den-upgrade refusal line > 1 s): NOT RUN
Could not desync: the client Glow tracks the server even with Remotes.DenChanged unparented (Collect/BuyEgg replies or polling update it; server 268 = client 268 after direct BuyEgg invokes), so the Upgrade button never showed enabled below 500. Code reading: ShopController upHold keeps the server answer 4 s (line ~559). Needs another desync method (e.g. a client-side patch of the Glow display, or a state where the server rejects for a reason other than Glow).

## Output
Server/client Output had no errors; only the 3 rbxassetid://203785492 ContentId warnings. Cleanup: Play stopped, StudioAsyncRaids cleared, DenChanged was client-side only (gone with Play), StudioMemoryProfiles left true.
