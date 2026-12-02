# F16 pass ownership retry (round 2, after commit eb24574): PASS (a), (b); (c) PASS as the recipe defines it, with a caveat
Lune: 653 passed, 0 failed. Place confirmed to contain PassCheckRetrySeconds (PurchaseService lines 237, 252).
Setup: ServerScriptService attributes set in Edit, PassCheckRetrySeconds=3; a temporary server Script (TmpF16Poll, deleted afterwards) printed on every change of PassCheckFailures or ownsPass("vip"). Times are seconds after the player joined.

## (a) PassCheckFailures=2, PassCheckStudioOwn="vip"
    [F16P] t=0.12 (join+0.00) failuresLeft=1 ownsVip=false
    [F16P] t=3.09 (join+2.97) failuresLeft=0 ownsVip=false
    [F16P] t=6.12 (join+6.00) failuresLeft=0 ownsVip=true
Checks at 0, 3, 6 s (3 s retry): two failures, third succeeds, vip on at 6.0 s. No errors or warns.

## (b) PassCheckFailures=7
    join+0.00 failuresLeft=6 / +3.00 5 / +5.97 4 / +9.07 3 / +12.04 2 / +15.00 1 / +18.02 0 ownsVip=false
    [F16P] t=21.21 (join+21.10) failuresLeft=0 ownsVip=true
Seven failed checks (past the old six-retry schedule), eighth check at 21.1 s turns vip on. No "stays off" warning anywhere in Output.

## (c) PassCheckStudioOwn unset, PassCheckFailures=0
    [F16P] armed failures=1 at 3.17   (set at runtime, 2 s after join)
    [F16P] after 10s failures= 1 13.18
No check consumed the armed failure during 10 s (3 s retry would have fired ~3 times): no retry thread, no further checks.
CAVEAT: all Purchases.passes ids are 0, so with the key unset loadPasses spawns no check at all; a real "answered, not owned" reply cannot be produced in Studio. That branch (answered -> return, no retry) is covered by the Lune source spec only, not observed live. Real pass ids needed for a live observation.

Screenshot: /Users/kianmalakooti/Code/raid-night/evidence/F16-pass-retry-playtest.jpg (phone-size not used; Studio viewport).
Cleanup: all ServerScriptService attributes cleared (GetAttributes empty), temp Script deleted, Studio back in Edit.
