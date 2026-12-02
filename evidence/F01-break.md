# F01 break attempts on the DataService remotes - PASS

Tester, 2026-11-30. Real tester account, solo playtest, client DataModel firing the remotes in
ReplicatedStorage.Remotes. Remotes owned by DataService: GetSettings, SaveSettings, GetOnboarding, AckOnboarding
(no client call can write a profile otherwise; there is no remote that sets Glow, critters, schema or saves).

Wrong types and numbers (SaveSettings returns false, nothing saved; settings stayed {sfx 0.44, music 0.33, reducedMotion true}):
"string", nil, musicVolume "loud", NaN, +inf with sfx -5, 1e308 with reducedMotion = 1, a table missing fields: all `false`.
A valid table with extra keys {glow = 999999999, __index = 1} -> true (extras ignored): afterwards glow 130492, den level 2, 14 critters, unchanged.
AckOnboarding with -1, {}, "nonexistent", a 100,000-character string: all `false`; "raidLogTip" -> true only because onboarding is already
complete ("already behind the player"). No errors in server Output.

Spam, 100 calls each in a loop (Net.Limits: GetSettings 3, SaveSettings 3, GetOnboarding 3, AckOnboarding 3 per 10 s):
GetSettings accepted=3 refused=97; GetOnboarding accepted=3 refused=97; AckOnboarding accepted=3 refused=97;
SaveSettings accepted=100 (by design per Net.lua: past the limit the latest request is kept and applied when the window reopens). No errors.
Glow, den level and critters unchanged afterwards; server Output stayed clean. Screenshot: evidence/F01-break-after-spam.jpg.
Not covered: other players' ids (these four remotes take no player id), and a real second client.
