# 39 scripter: F12 review 12 fixes

All in PurchaseService.luau (PS), Economy.luau (E), Analytics.luau, specs. Four commands clean (728 specs pass).

## Per item
- SF1 offers: `E.shopOffers(catalog, policy, owns, player?, now?)` (E:~480-540). Event pass hidden when `player.eventPasses[currentEventId]` exists. New `E.shieldAddsFullTime(shieldUntil, now)` (E:465): shield offered only if max(shieldUntil,now) + purchasedSeconds <= now + maxStackSeconds (same formula as RaidRules.applyPurchasedShield; spec compares them). `PS.offers` (PS:181) passes `{shieldUntil, eventPasses}` and `os.time()`. canGrant unchanged for the shield. Client shape is unchanged: no client edit needed.
- SF2 refusal: PS `refusalReason` (PS:382) and the canGrant step in `decide` (PS:~460-472): `warn` with userId, PurchaseId, product, reason, plus `AnalyticsService.track(player, "purchase_refused", {product, reason})`. New event in Analytics.luau (reasons: off, product, restricted, policy_unknown, cap, owned, event, other). PurchaseId is NOT in the analytics event (schema allows no free text/36-char GUID); it is in the warn. Open: design/ANALYTICS.md (not mine to edit) needs a `purchase_refused` row; Analytics.spec lists it in EXTRA_EVENTS meanwhile.
- SF3 guards: PurchaseSource.spec: hook guard (early return first, called once), `studio.*` writes only in setFlag/setPolicy/testHook plus the 3 PlayerRemoving clears, `Config.Flags.purchases == false` unconditional.
- Nit4: `Economy.processReceipt` wraps grant in pcall; false/error calls new optional `steps.undo` and answers NotProcessedYet (E:~447-456). PS passes `undo` (PS:483) that clears `profile.receipts[purchaseId]`. canGrant event check now matches `grantEventPass` key rule (1-100 char string; PS:~370). Spec: "a grant that fails or errors takes the receipt back".
- Nit5: `purchase` logs `info.CurrencySpent` when a number >= 0, else `item.price` (PS:~500).
- Nit6: no code change needed. The PromptGamePassPurchaseFinished path (PS:~745) already logs only after `ownsPassAsync` (UserOwnsGamePassAsync) confirms ownership. A free trial that is owned still logs the full price; Roblox gives no spent amount on this path. Say if you want price 0 there.
- Nit8: WARNING added to the hook header (PS:58).
- docs/contracts.md updated (analytics table, ProcessReceipt, Shop offers).

## Hook steps for the playtester (execute_luau in Studio server; H = game.ServerStorage.ReceiptTestHook, uid = test player UserId)
1. `H:Invoke("flag","on")`, `H:Invoke("policy",uid,"open")`. Do NOT tap Buy in the shop.
2. Event pass: `offers` lists eventPass. `receipt uid eventPass e1` -> PurchaseGranted. `offers` no longer lists eventPass. `receipt uid eventPass e2` -> NotProcessedYet; Output shows "refused receipt e2 ... (owned)".
3. Shield cap: `receipt uid shield s1`, `s2` (16 h), `s3` (24 h, at cap). After s2 `offers` still lists shield only if remaining + 8 h <= 24 h: it does not after s2 (16 h + 8 h = 24 h fits, so still listed), after s3 it is gone. `receipt uid shield s4` -> NotProcessedYet with reason "cap". `state` shows shieldUntil.
4. Lantern Night: `receipt uid lanternNight l1` -> PurchaseGranted. Check the income boost really applies: run `state`, wait ~10 s, compare Glow rate vs before (or read IncomeService factor / the LanternNight announce remote on the client); it must be +50% for an open-policy player and absent under `policy uid restricted`.
5. Receipt under flag off: `H:Invoke("flag","off")` then `receipt uid shield s5` -> NotProcessedYet, nothing granted, Output "refused ... (off)"; `flag on` and the same `s5` -> PurchaseGranted.
6. Restricted: `policy uid restricted`, `receipt uid shield s6` -> NotProcessedYet, reason restricted.
7. Redelivery: repeat any granted id -> PurchaseGranted, nothing granted again.
8. `flag reset`, `policy uid reset` when done.

## Not run
Not played in Studio: static checks and Lune specs only.
