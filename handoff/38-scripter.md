# 38 scripter: F12 Studio test hook

## What changed
- `src/Server/Services/PurchaseService.luau`: Studio-only `ServerStorage.ReceiptTestHook` (BindableFunction), installed in `start()` only when `RunService:IsStudio()`. Commands are listed in the file header.
- Config is deep-frozen, so `Config.Flags.purchases` and product ids cannot be changed at runtime. Instead PurchaseService has an in-memory `studio` override table (set only by the hook): flag override, a test catalog copy with ids 9000001+ and a test event id, per-player policy, per-player "profile hidden", receipt wait. The committed Config is untouched.
- Seams (no grant-logic bypass): `catalog()` replaces direct `Config.Purchases` reads in offers/perkActive/canGrant/grant/decide; `profileOf()` wraps `DataService.getProfile` in `decide`; `policyOf` reads the flag override. `Economy.productById(id, catalog?)` takes an optional catalog (spec added). The real `processReceipt`, `decide`, `Economy.processReceipt`, `canGrant`, `grant`, `saveNow` all run unchanged.
- `tests/specs/Purchases.spec.luau` (productById), `tests/specs/PurchaseSource.spec.luau` (source patterns renamed for the seams).

## Calls (from Studio server context, e.g. execute_luau; `H = game.ServerStorage.ReceiptTestHook`; `uid` = a real test player's UserId)
- `H:Invoke("flag","on")` purchases on + test ids + event id. `("flag","off")` kill switch (ids kept). `("flag","reset")` back to Config.
- `H:Invoke("policy", uid, "restricted"|"open"|"unknown"|"reset")` (also pushes the Glow input to IncomeService).
- `H:Invoke("offers", uid)` -> `offers [keys] | restricted ... | purchasesEnabled ...`.
- `H:Invoke("receipt", uid, "shield", "p1")` -> `PurchaseGranted | before: glow .. receipts N | after: ...`. Same call again = redelivery: grants nothing, answers PurchaseGranted.
- Before-load case: `H:Invoke("waitSeconds", 3)`; `H:Invoke("hideProfile", uid, true)`; `H:Invoke("receipt", uid, "shield", "p2")` -> `NotProcessedYet` after 3 s, nothing recorded. Then `("hideProfile", uid, false)` and the same receipt -> `PurchaseGranted`, receipts +1. To see "wait then grant" without a retry, run the first receipt in `task.spawn` and unhide within the wait.
- `H:Invoke("state", uid)` glow/shield/receipts/eventPasses/accessories.
- Glow check: `policy uid restricted`, `flag on`: `offers` must list no shield/lanternNight/eventPass/vip/vaultSlot/autoCollect/raidScout; `receipt ... shield` -> NotProcessedYet, nothing granted. With `open`: shield granted. `unknown` fails closed like restricted.
- Product ids unrandom: products are shield/lanternNight/eventPass only (see source spec).

## Not testable in Studio
- A real MarketplaceService prompt and Roblox's own redelivery timing (ids are 0 until the owner creates them).
- The hook needs a real Player in the session (decide looks the player up); a userId not in the game answers NotProcessedYet immediately.
- A real PolicyService answer; an override can be replaced by the real one only after `("policy", uid, "reset")` plus a rejoin (reset does not re-ask).
- Studio saves: use the memory-profile switch from docs/contracts.md if API access is off; `saveNow` must confirm.

## Open questions
None. Not run in Studio beyond static checks (tests, stylua, selene, luau-analyze clean; luau-analyze on Server files only reports Roblox globals).
