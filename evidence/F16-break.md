# F16 abuse: PASS for what was run (client datamodel)
ReportBlocked fired with: string, number, bool, -5, NaN, inf, {-1}, {0}, {1.5}, {"a"}, {NaN}, {inf}, {{}}, {1e300}, a 5000-entry list, a 201-entry list, a sparse table, a keyed table, {} and no argument. StartRaid invoked with "x", NaN, wrong-type token, inf, 5000-char token, 1e300, table token, nil, empty string, forged id: every call returned nil. JoinRevengeServer("x", n) x5 returned a status table (not examined further). Spam: 100 ReportBlocked and 100 StartRaid with forged ids: 100/100 returned nil. The server block list was not poisoned. No server or client errors in Output. The spent token was refused (RevengeExpired). Not run: negative/huge numbers for JoinRevengeServer beyond strings.

## Round 2: JoinRevengeServer (RemoteFunction, Net.Limits = 2) from the client, test profile in Studio memory
Called with: "x", -5, 0, math.huge, -math.huge, NaN, 1e300, true, {}, {1}, {raid="x"}, "", 5000-char string, "forged-raid-id-123", nil, Vector3, -1e9.
Results: first two calls returned status table with reason SwitchedOff; all the rest reason Busy (rate limit). None returned Arrived, no error thrown on the client (pcall true each time).
100-call loop with forged ids "forged-1".."forged-100": 100/100 reason Busy, 0 errors, no teleport.
Server and client Output: no errors or warnings during or after (only the usual ContentId asset-type notices). PASS.
Note: because the limiter answered Busy from call 3 on, validation of each value past the limiter was only exercised for "x" and -5 (SwitchedOff, i.e. refused before any lookup). The spec/Lune layer covers token validity.
Screenshot: /Users/kianmalakooti/Code/raid-night/evidence/F16-pass-retry-playtest.jpg
