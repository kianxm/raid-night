# Review rubric

Score each 0 (fails), 1 (partly), 2 (holds), with file, line and a quoted line of evidence. Skip style and naming.

## Data
- Player data is loaded and saved through one module with session locking.
- Saves happen on leave and on shutdown; a failed load never overwrites good data.
- The schema has a version and defaults for new fields.

## Remotes
- Every server handler checks permission, argument types, value ranges and rate.
- The client never sends a price, an amount or a result.
- Nothing secret is in ReplicatedStorage.

## Money
- Robux purchases are granted only in ProcessReceipt, which records the purchase ID in the loaded profile before confirming, returns NotProcessedYet when the profile isn't loaded, and is safe to run twice.
- Product and pass IDs match the design.
- Random items show their odds before purchase and respect PolicyService.

## Game rules
- Currency, inventory, progression and every luck roll are decided on the server.
- Timers and cooldowns use server time.

## AI-code hazards
- No `wait(`, `spawn(`, `delay(`, deprecated teleport calls or `PromptProductPurchaseFinished` used to grant.
- No bare `SetAsync` where two servers could race.
